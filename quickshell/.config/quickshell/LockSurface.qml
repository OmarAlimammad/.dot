pragma ComponentBehavior: Bound
// LockSurface.qml — what the lock screen draws on each screen (the state is
// in Lock.qml): the wallpaper, pulled out of focus; the clock and date; the
// password field with the keyboard layout and what went wrong; Spotify with
// its controls; the volume / brightness OSD; the battery, notifications and
// when it locked; suspend, reboot and shut down (click twice: the first click
// turns the button red).
//
// Keys: type the password, Enter checks it, Backspace erases a character,
// Ctrl + Backspace / Ctrl + U / Esc the whole thing; Esc on an empty field
// stops a ringing timer, or closes the preview. Esc, or a click anywhere else, also says "no" to a
// red power button. The media and volume keys work as always.

import QtQuick
import QtQuick.Effects
import Quickshell

Item {
  id: root

  property bool preview: false

  // the clock grows with the screen; the rest stays at the shell's sizes
  readonly property real scale_: Math.max(0.75, Math.min(1.6, height / 1080))

  // false for the first frame, so everything animates in
  property bool shown: false
  readonly property bool up: shown && !Lock.unlocking
  Component.onCompleted: { shown = true; forceActiveFocus() }

  focus: true
  Keys.onPressed: event => {
    const ctrl = event.modifiers & Qt.ControlModifier
    const k = event.key
    if (k === Qt.Key_Return || k === Qt.Key_Enter) Lock.submit()
    else if (k === Qt.Key_Backspace) Lock.erase(ctrl)
    else if (k === Qt.Key_U && ctrl) Lock.erase(true)
    else if (k === Qt.Key_Escape) {
      if (content.asking !== "") content.asking = ""            // "no" to a power button
      else if (Lock.buffer !== "") Lock.erase(true)
      else if (Chrono.ringing) Chrono.stopRinging()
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

  // Clicking anywhere gives the keyboard back to the field
  MouseArea {
    anchors.fill: parent
    onClicked: root.forceActiveFocus()
  }

  // ── the wallpaper, blurred and dimmed ─────────────────────────────────────
  Image {
    id: wall
    anchors.fill: parent
    source: Lock.wallpaperUrl          // already in memory (Lock.qml), if nothing here differs
    fillMode: Image.PreserveAspectCrop
    sourceSize: Lock.wallpaperSize
    asynchronous: true
    visible: false
  }

  MultiEffect {
    anchors.fill: parent
    source: wall
    visible: wall.status === Image.Ready
    autoPaddingEnabled: false
    blurEnabled: true
    blurMax: 64
    // in: from sharp to frosted; out (unlocking): back to sharp
    blur: root.up ? 1 : 0
    saturation: root.up ? -0.15 : 0
    // a slight zoom hides the blur's soft edges
    scale: root.up ? 1.06 : 1
    Behavior on blur { Anim { kind: "slow" } }
    Behavior on saturation { Anim { kind: "slow" } }
    Behavior on scale { Anim { kind: "slow" } }
  }

  Rectangle {
    anchors.fill: parent
    color: Theme.bg0h
    opacity: root.up ? 0.5 : 0
    Behavior on opacity { Anim { kind: "slow" } }
  }

  // ── everything on top fades and rises in, quicker out than in ─────────────
  Item {
    id: content
    anchors.fill: parent
    opacity: root.up ? 1 : 0
    transform: Translate {
      y: root.up ? 0 : 2 * Theme.rise
      Behavior on y { Anim { kind: root.up ? "slow" : "exit" } }
    }
    Behavior on opacity { Anim { kind: root.up ? "slow" : "exit" } }

    // ── clock ───────────────────────────────────────────────────────────────
    SystemClock {
      id: clock
      precision: SystemClock.Minutes
    }

    Column {
      id: clockBlock
      anchors.horizontalCenter: parent.horizontalCenter
      y: parent.height * 0.13
      spacing: Theme.sp.xxs

      Row {
        anchors.horizontalCenter: parent.horizontalCenter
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
            font.pixelSize: Math.round(132 * root.scale_)
            font.bold: true
            renderType: Text.CurveRendering
          }
        }
      }

      Label {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatDate(clock.date, "dddd, d MMMM")
        color: Theme.textMid
        font.pixelSize: Math.round(22 * root.scale_)
        font.letterSpacing: 1
      }
    }

    // ── volume / brightness / toggles (Osd.qml can't show over the lock) ────
    OsdCard {
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.top: clockBlock.bottom
      anchors.topMargin: Theme.sp.xl
      width: implicitWidth
      height: implicitHeight
      readonly property bool up: Osd.shown && !root.preview    // the preview has the real one
      opacity: up ? 1 : 0
      visible: opacity > 0
      transform: Translate {
        y: up ? 0 : Theme.rise
        Behavior on y { Anim { kind: up ? "enter" : "exit" } }
      }
      Behavior on opacity { Anim { kind: up ? "enter" : "exit" } }
    }

    // ── the password ────────────────────────────────────────────────────────
    Column {
      id: auth
      anchors.horizontalCenter: parent.horizontalCenter
      y: parent.height * 0.52
      spacing: Theme.sp.md

      Card {
        id: field
        width: Theme.notifWidth
        height: Theme.ctl.lg + Theme.sp.md
        transform: Translate { id: shake }

        readonly property bool idle: !Lock.unlocking && !Lock.checking && !Lock.messageIsError && Lock.buffer === ""
        readonly property color state_: Lock.unlocking ? Theme.ok
          : Lock.messageIsError && !Lock.checking ? Theme.crit
          : idle ? Theme.controlHover : Theme.accent
        border.color: state_
        Behavior on border.color { CAnim {} }

        Icon {
          x: Theme.sp.lg
          anchors.verticalCenter: parent.verticalCenter
          glyph: Lock.unlocking ? "\u{f0fc6}" : "\u{f033e}"          // 󰿆 / 󰌾
          color: field.idle ? Theme.textMid : field.state_
        }

        // one square per character, popping in as you type
        Row {
          id: dots
          anchors.centerIn: parent
          spacing: Theme.sp.sm
          Repeater {
            model: Math.min(Lock.buffer.length, 18)
            Rectangle {
              width: Theme.sp.sm
              height: width
              color: Theme.textBody
              scale: 0
              Component.onCompleted: scale = 1
              Behavior on scale { Anim { kind: "pop" } }
            }
          }
          // while PAM checks, the dots breathe
          SequentialAnimation on opacity {
            running: Lock.checking && Theme.motion > 0
            loops: Animation.Infinite
            NumberAnimation { to: 0.3; duration: Theme.dur.breath; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: Theme.dur.breath; easing.type: Easing.InOutSine }
            onRunningChanged: if (!running) dots.opacity = 1
          }
        }

        Label {
          anchors.centerIn: parent
          visible: Lock.buffer === "" && !Lock.checking && !Lock.unlocking
          text: "password"
          color: Theme.textLow
        }

        // keyboard layout (SUPER + Space switches it here too)
        Chip {
          anchors.right: parent.right
          anchors.rightMargin: Theme.sp.md
          anchors.verticalCenter: parent.verticalCenter
          visible: Lock.layout !== ""
          text: Lock.layout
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

      // what's going on, always one line high so nothing jumps
      Label {
        width: field.width
        height: Theme.sp.lg + Theme.sp.xxs
        horizontalAlignment: Text.AlignHCenter
        text: Lock.unlocking ? "welcome back"
            : Lock.checking ? "checking…"
            : Lock.message !== "" ? Lock.message + (Lock.messageIsError && Lock.failures > 1 ? "  ·  " + Lock.failures + " tries" : "")
                + (Lock.caps ? "  ·  Caps Lock is on" : "")
            : Lock.caps ? "Caps Lock is on"
            : root.preview ? "preview · Enter checks the password · Esc closes"
            : "Enter unlocks · Esc clears"
        color: Lock.unlocking ? Theme.ok
             : Lock.checking ? Theme.accent
             : Lock.messageIsError ? Theme.crit
             : Lock.caps ? Theme.warn
             : Lock.message !== "" ? Theme.textMid
             : Theme.textLow
        font.pixelSize: Theme.textSm
        Behavior on color { CAnim {} }
      }
    }

    // ── Spotify ─────────────────────────────────────────────────────────────
    MediaCard {
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.top: auth.bottom
      anchors.topMargin: Theme.sp.xl
      width: field.width
      color: Theme.card
      visible: Media.active
    }

    // ── a timer's time is up ────────────────────────────────────────────────
    RingCard {
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: parent.bottom
      anchors.bottomMargin: Theme.sp.xl
      width: implicitWidth
      height: implicitHeight
      opacity: Chrono.ringing ? 1 : 0
      visible: opacity > 0
      Behavior on opacity { Anim { kind: Chrono.ringing ? "enter" : "exit" } }
    }

    // ── bottom left: battery · notifications · since when ──────────────────
    Row {
      anchors.left: parent.left
      anchors.bottom: parent.bottom
      anchors.margins: Theme.sp.xl
      height: Theme.ctl.lg
      spacing: Theme.sp.lg

      Repeater {
        model: [
          { show: Power.present, icon: Power.icon, text: Power.capacity + "%",
            color: Power.critical ? Theme.crit : Power.warning ? Theme.warn : Theme.bright(Theme.hue.battery) },
          { show: Notifs.history.length > 0, icon: Notifs.dnd ? "\u{f009b}" : "\u{f009a}", text: String(Notifs.history.length),
            color: Theme.bright(Notifs.dnd ? Theme.hue.dnd : Theme.hue.notifs) },
          { show: true, icon: "\u{f033e}", text: "since " + Qt.formatTime(Lock.since, "HH:mm"),
            color: Theme.textLow },
        ]
        Row {
          required property var modelData
          visible: modelData.show
          height: parent.height
          spacing: Theme.sp.sm
          Icon {
            anchors.verticalCenter: parent.verticalCenter
            glyph: parent.modelData.icon
            color: parent.modelData.color
          }
          Label {
            anchors.verticalCenter: parent.verticalCenter
            text: parent.modelData.text
            color: Theme.textMid
          }
        }
      }
    }

    // ── bottom right: suspend · reboot · shut down (click twice) ───────────
    property string asking: ""
    Timer { id: askTimeout; interval: 4000; onTriggered: content.asking = "" }

    Row {
      id: powerButtons
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      anchors.margins: Theme.sp.xl
      spacing: Theme.sp.sm

      Repeater {
        model: [
          { key: "suspend",  icon: "\u{f04b2}", title: "Suspend",   cmd: ["systemctl", "suspend"] },
          { key: "reboot",   icon: "\u{f0709}", title: "Reboot",    cmd: ["systemctl", "reboot"] },
          { key: "shutdown", icon: "\u{f0425}", title: "Shut down", cmd: ["systemctl", "poweroff"] },
        ]
        Button {
          id: button
          required property var modelData
          readonly property bool asking: content.asking === modelData.key
          size: Theme.ctl.lg
          icon: modelData.icon
          on: asking
          hue: Theme.hue.power
          onClicked: {
            if (asking) {
              content.asking = ""
              Quickshell.execDetached(modelData.cmd)
            } else {
              content.asking = modelData.key
              askTimeout.restart()
            }
            root.forceActiveFocus()
          }
        }
      }
    }
  }

  // Every press, wherever it lands, passes through here first: anything but
  // the red power button itself says "no" to it. The press then goes on to
  // whatever is underneath, as if this weren't here.
  MouseArea {
    anchors.fill: parent
    onPressed: mouse => {
      mouse.accepted = false
      const p = powerButtons.mapFromItem(root, mouse.x, mouse.y)
      const button = powerButtons.childAt(p.x, p.y)
      if (!button || !button.asking) content.asking = ""
      root.forceActiveFocus()
    }
  }
}
