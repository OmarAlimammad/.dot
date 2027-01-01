pragma ComponentBehavior: Bound
// LockSurface.qml — what the lock screen draws on each screen (the state is
// in Lock.qml): the wallpaper, sharp and whole, and everything else small in its
// two lower corners.
//
//   left    the song, or a timer that rings; the clock; and the date. Typing
//           turns the date into the password, a square per letter, and the same
//           line says what went wrong.
//   right   the notifications and the battery; the volume / brightness while
//           you change them; suspend, reboot and shut down when the mouse comes
//           to that corner (click twice: the first click asks).
//
// The song and the timer show their controls when the mouse comes to their corner. The parts:
// LockWord.qml (words), LockAct.qml (words to click), LockSide.qml (what takes
// turns on the right), LockShade.qml (the shade behind it all).
//
// Keys: type the password, Enter checks it, Backspace erases a character,
// Ctrl + Backspace / Ctrl + U / Esc the whole thing; Esc with nothing typed
// stops a ringing timer, or closes the preview. Esc, or a click anywhere else,
// also says "no" to suspend, reboot or shut down. The media and volume keys
// work as always.

import QtQuick
import Quickshell

Item {
  id: root

  property bool preview: false

  // the clock and the lines (LockWord.qml) grow with the screen
  readonly property real scale_: Lock.scale
  readonly property int edge: Math.round(2 * Theme.sp.xl * scale_)     // to the screen's edges
  readonly property int lineSize: Math.round(Theme.textLg * scale_)

  // false for the first frame, so everything animates in
  property bool shown: false
  readonly property bool up: shown && !Lock.unlocking
  Component.onCompleted: { shown = true; forceActiveFocus() }

  property string asking: ""             // the power word that was clicked once
  property int tried: 0                  // how long the password was that was wrong

  focus: true
  Keys.onPressed: event => {
    const ctrl = event.modifiers & Qt.ControlModifier
    const k = event.key
    if (k === Qt.Key_Return || k === Qt.Key_Enter) {
      if (Lock.buffer !== "" && !Lock.checking) tried = Lock.buffer.length
      Lock.submit()
    }
    else if (k === Qt.Key_Backspace) Lock.erase(ctrl)
    else if (k === Qt.Key_U && ctrl) Lock.erase(true)
    else if (k === Qt.Key_Escape) {
      if (asking !== "") asking = ""                            // "no" to a power word
      else if (Lock.buffer !== "") Lock.erase(true)
      else if (Chrono.ringing) Chrono.stopRinging()
      else if (Lock.message !== "") Lock.erase(true)
      else if (root.preview) Lock.preview(false)
    }
    else if (event.text !== "" && event.text.charCodeAt(0) >= 32
             && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)))
    {
      Lock.sawLetter(event.text, (event.modifiers & Qt.ShiftModifier) !== 0)
      Lock.type(event.text)
    }
    else {
      if (k === Qt.Key_CapsLock) Lock.checkCaps()
      return
    }
    event.accepted = true
  }
  Keys.onReleased: event => { if (event.key === Qt.Key_CapsLock) Lock.checkCaps() }

  // Clicking anywhere gives the keyboard back to the password
  MouseArea {
    anchors.fill: parent
    onClicked: root.forceActiveFocus()
  }

  // ── the wallpaper ─────────────────────────────────────────────────────────
  Image {
    anchors.fill: parent
    source: Lock.wallpaperUrl          // already in memory (Lock.qml), if nothing here differs
    fillMode: Image.PreserveAspectCrop
    sourceSize: Lock.wallpaperSize
    asynchronous: true
  }

  // ── everything on top fades and rises in, quicker out than in ─────────────
  Item {
    id: content
    anchors.fill: parent
    opacity: root.up ? 1 : 0
    Behavior on opacity { Anim { kind: root.up ? "slow" : "exit" } }

    LockShade {
      width: Math.round(parent.width * 0.36)
      height: Math.round(parent.height * 0.5)
    }
    LockShade {
      mirrored: true
      width: Math.round(parent.width * 0.24)
      height: Math.round(parent.height * 0.28)
      strength: 0.85
    }

    // ── left ────────────────────────────────────────────────────────────────
    Item {
      anchors { left: parent.left; bottom: parent.bottom }
      width: Math.max(Math.round(640 * root.scale_), lines.width + 2 * root.edge)
      height: lines.height + 2 * root.edge

      // the mouse is in this corner. The words to click have to be inside it:
      // beside it they would take the mouse from it, and it would hide them again
      HoverHandler { id: here }

      Column {
        id: lines
        anchors { left: parent.left; bottom: parent.bottom; margins: root.edge }
        spacing: Theme.sp.sm
        transform: Translate {
          y: root.shown ? 0 : 2 * Theme.rise
          Behavior on y { Anim { kind: "slow" } }
        }

        // a ringing timer, else Spotify; the controls come with the mouse
        Item {
          id: above
          readonly property var ringing: Chrono.ringing
          visible: ringing !== null || Media.active
          width: aboveRow.implicitWidth
          height: root.lineSize + Theme.sp.md
          readonly property bool hovered: here.hovered

          Row {
            id: aboveRow
            height: parent.height
            spacing: Theme.sp.xl
            LockWord {
              readonly property string name: above.ringing?.name ?? ""
              width: Math.min(implicitWidth, 560 * root.scale_)
              text: above.ringing ? (name !== "" ? name + ": time's up" : "time's up") : Media.player?.trackTitle ?? ""
              color: above.ringing ? Theme.bright(Theme.hue.timer) : Media.playing ? Theme.textBody : Theme.textMid
              font.bold: above.ringing !== null
            }
            Item {
              width: Math.max(controls.implicitWidth, esc.visible ? esc.implicitWidth : 0)
              height: parent.height
              LockWord {
                id: esc
                visible: above.ringing !== null
                text: "Esc stops"
                color: Theme.textMid
                opacity: above.hovered ? 0 : 1
                Behavior on opacity { Anim { kind: "hover" } }
              }
              Row {
                id: controls
                height: parent.height
                spacing: Theme.sp.xl
                opacity: above.hovered ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { Anim { kind: "hover" } }
                LockAct {
                  visible: above.ringing !== null
                  text: "5 more minutes"
                  onClicked: if (above.ringing) Chrono.more(above.ringing.id, 300000)
                }
                LockAct {
                  visible: above.ringing !== null
                  text: "stop"
                  main: true
                  onClicked: if (above.ringing) Chrono.remove(above.ringing.id)
                }
                LockAct {
                  visible: above.ringing === null && (Media.player?.canGoPrevious ?? false)
                  text: "back"
                  onClicked: Media.player?.previous()
                }
                LockAct {
                  visible: above.ringing === null && (Media.player?.canTogglePlaying ?? false)
                  text: Media.playing ? "pause" : "play"
                  main: true
                  onClicked: Media.player?.togglePlaying()
                }
                LockAct {
                  visible: above.ringing === null && (Media.player?.canGoNext ?? false)
                  text: "next"
                  onClicked: Media.player?.next()
                }
              }
            }
          }
        }

        // the clock
        SystemClock {
          id: clock
          precision: SystemClock.Minutes
        }
        Row {
          x: -Math.round(4 * root.scale_)        // its ink stands over the date's
          Repeater {
            model: [
              { text: Qt.formatTime(clock.date, "HH"), color: Theme.textHi },
              { text: ":",                             color: Theme.bright(Theme.hue.clock) },
              { text: Qt.formatTime(clock.date, "mm"), color: Theme.textHi },
            ]
            Label {
              required property var modelData
              text: modelData.text
              color: modelData.color
              font.pixelSize: Math.round(96 * root.scale_)
              font.bold: true
              lineHeight: 0.9
              renderType: Text.CurveRendering
            }
          }
        }

        // the date, which is also where you type, and where it answers
        Row {
          id: line
          readonly property bool failed: Lock.messageIsError && !Lock.checking
          readonly property int letters: Lock.buffer.length > 0 ? Lock.buffer.length
                                       : failed && Lock.message === Lock.wrong ? root.tried : 0
          readonly property bool typing: letters > 0 && !Lock.unlocking
          height: Math.round(30 * root.scale_)
          spacing: Theme.sp.lg
          transform: Translate { id: shake }

          // one square per character, popping in as you type
          Row {
            id: dots
            visible: line.typing
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.sp.sm
            Repeater {
              model: line.typing ? Math.min(line.letters, 32) : 0
              Rectangle {
                width: Theme.sp.sm
                height: width
                color: line.failed ? Theme.crit : Theme.textBody
                scale: 0
                Component.onCompleted: scale = 1
                Behavior on scale { Anim { kind: "pop" } }
              }
            }
            // while PAM checks, the squares breathe
            SequentialAnimation on opacity {
              running: Lock.checking && Theme.motion > 0
              loops: Animation.Infinite
              NumberAnimation { to: 0.3; duration: Theme.dur.breath; easing.type: Easing.InOutSine }
              NumberAnimation { to: 1; duration: Theme.dur.breath; easing.type: Easing.InOutSine }
              onRunningChanged: if (!running) dots.opacity = 1
            }
          }

          LockWord {
            visible: !line.typing && (Lock.unlocking || Lock.message === "")
            text: Lock.unlocking ? "welcome back" : Qt.formatDate(clock.date, "dddd, d MMMM")
            color: Lock.unlocking ? Theme.ok : Theme.textBody
            font.pixelSize: Math.round(20 * root.scale_)
          }

          // PAM's own words (faillock's "account locked", …), or ours
          LockWord {
            visible: Lock.message !== "" && !Lock.unlocking
            width: Math.min(implicitWidth, root.width * 0.6)
            text: Lock.message + (Lock.message === Lock.wrong && Lock.failures > 1 ? ", " + Lock.failures + " tries" : "")
            color: Lock.messageIsError ? Theme.crit : Theme.textMid
          }

          LockWord {
            visible: Lock.caps && !Lock.unlocking
            text: "Caps Lock is on"
            color: Theme.warn
          }

          // keyboard layout (SUPER + Space switches it here too)
          LockWord {
            visible: line.typing && !line.failed && Lock.layout !== ""
            text: Lock.layout.toLowerCase()
            color: Theme.textMid
            font.pixelSize: Math.round(Theme.textMd * root.scale_)
          }

          LockWord {
            visible: root.preview && !line.typing && Lock.message === "" && !Lock.unlocking
            text: "a preview: Esc closes it"
            color: Theme.textLow
            font.pixelSize: Math.round(Theme.textMd * root.scale_)
          }

          SequentialAnimation {
            id: shakeAnim
            NumberAnimation { target: shake; property: "x"; to: -12 * Theme.motion; duration: 45 }
            NumberAnimation { target: shake; property: "x"; to: 10 * Theme.motion; duration: 70 }
            NumberAnimation { target: shake; property: "x"; to: -6 * Theme.motion; duration: 60 }
            NumberAnimation { target: shake; property: "x"; to: 3 * Theme.motion; duration: 50 }
            NumberAnimation { target: shake; property: "x"; to: 0; duration: 40 }
          }
          Connections {
            target: Lock
            function onRejected() { shakeAnim.restart() }
          }
        }
      }
    }

    // ── right ───────────────────────────────────────────────────────────────
    Item {
      id: corner
      anchors { right: parent.right; bottom: parent.bottom }
      width: Math.round(460 * root.scale_)
      height: Math.round(180 * root.scale_)

      HoverHandler {
        id: near
        onHoveredChanged: if (!hovered) root.asking = ""
      }
      readonly property bool power: near.hovered || root.asking !== ""
      readonly property bool osd: Osd.shown && !root.preview      // the preview has the real one

      // at rest: what's waiting, and the battery
      LockSide {
        on: !corner.power && !corner.osd
        LockWord {
          visible: Notifs.history.length > 0
          text: Notifs.history.length + " new"
          color: Notifs.dnd ? Theme.textMid : Theme.bright(Theme.hue.notifs)
        }
        LockWord {
          visible: Power.present
          text: Power.capacity + (Power.charging ? ", charging" : "")
          color: Power.critical ? Theme.crit : Power.warning ? Theme.warn : Theme.bright(Theme.hue.battery)
          font.bold: true
        }
      }

      // the volume, the brightness, or a word ("mic muted"): Osd.qml can't show over the lock
      LockSide {
        on: corner.osd && !corner.power
        spacing: Theme.sp.lg
        LockWord { visible: Osd.level; text: Osd.what }
        Meter {
          visible: Osd.level
          anchors.verticalCenter: parent.verticalCenter
          width: 160
          height: Theme.sp.xs + Theme.sp.xxs
          value: Osd.value / 100
          fill: Theme.bright(Osd.hue)
        }
        LockWord {
          text: Osd.level ? Osd.amount : Osd.text
          color: Theme.textHi
          font.bold: true
        }
      }

      // the mouse is here: suspend · reboot · shut down
      LockSide {
        id: powerWords
        on: corner.power
        Repeater {
          model: [
            { title: "suspend",   cmd: ["systemctl", "suspend"] },
            { title: "reboot",    cmd: ["systemctl", "reboot"] },
            { title: "shut down", cmd: ["systemctl", "poweroff"] },
          ]
          LockAct {
            id: word
            required property var modelData
            readonly property bool asked: root.asking === modelData.title
            text: modelData.title + (asked ? "? click again" : "")
            color: asked ? Theme.crit : hot ? Theme.textHi : Theme.textBody
            font.bold: asked
            onClicked: {
              if (asked) {
                root.asking = ""
                Quickshell.execDetached(modelData.cmd)
              } else {
                root.asking = modelData.title
                askTimeout.restart()
              }
            }
          }
        }
      }
    }
    Timer { id: askTimeout; interval: 4000; onTriggered: root.asking = "" }
  }

  // Every press, wherever it lands, passes through here first: anything but
  // the word that asks says "no" to it. The press then goes on to whatever is
  // underneath, as if this weren't here.
  MouseArea {
    anchors.fill: parent
    onPressed: mouse => {
      mouse.accepted = false
      const p = powerWords.mapFromItem(root, mouse.x, mouse.y)
      const word = powerWords.childAt(p.x, powerWords.height / 2)
      if (!word || !word.asked) root.asking = ""
      root.forceActiveFocus()
    }
  }
}
