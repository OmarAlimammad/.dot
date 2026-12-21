pragma ComponentBehavior: Bound
// LockSurface.qml — what the lock screen draws on each screen (the state is
// in Lock.qml): the wallpaper, pulled out of focus; the clock and date; the
// password field with the keyboard layout and what went wrong; Spotify with
// its controls; the volume / brightness OSD; the battery, notifications and
// when it locked; suspend, reboot and shut down (click twice).
//
// Keys: type the password, Enter checks it, Backspace erases a character,
// Ctrl + Backspace / Ctrl + U / Esc the whole thing; in the preview, Esc on an
// empty field closes it. The media and volume keys work as always.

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
      if (Lock.buffer !== "") Lock.erase(true)
      else if (root.preview) Lock.preview(false)
    }
    else if (event.text !== "" && event.text.charCodeAt(0) >= 32
             && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)))
      Lock.type(event.text)
    else return
    event.accepted = true
  }

  // Clicking anywhere gives the keyboard back to the field
  MouseArea {
    anchors.fill: parent
    onClicked: root.forceActiveFocus()
  }

  // ── the wallpaper, blurred and dimmed ─────────────────────────────────────
  Image {
    id: wall
    anchors.fill: parent
    source: "file://" + Lock.wallpaper
    fillMode: Image.PreserveAspectCrop
    sourceSize: Qt.size(root.width, root.height)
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
    Behavior on blur { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
    Behavior on saturation { NumberAnimation { duration: 500 } }
    Behavior on scale { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
  }

  Rectangle {
    anchors.fill: parent
    color: Theme.bg0h
    opacity: root.up ? 0.5 : 0
    Behavior on opacity { NumberAnimation { duration: 400 } }
  }

  // ── everything on top fades and rises in together ─────────────────────────
  Item {
    id: content
    anchors.fill: parent
    opacity: root.up ? 1 : 0
    transform: Translate { y: root.up ? 0 : 16 }
    Behavior on opacity { NumberAnimation { duration: Lock.unlocking ? 250 : 400; easing.type: Easing.OutCubic } }

    // ── clock ───────────────────────────────────────────────────────────────
    SystemClock {
      id: clock
      precision: SystemClock.Minutes
    }

    Column {
      id: clockBlock
      anchors.horizontalCenter: parent.horizontalCenter
      y: parent.height * 0.13
      spacing: 2

      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        Repeater {
          model: [
            { text: Qt.formatTime(clock.date, "HH"), color: Theme.fg0 },
            { text: ":",                             color: Theme.purpleB },
            { text: Qt.formatTime(clock.date, "mm"), color: Theme.fg0 },
          ]
          Text {
            required property var modelData
            text: modelData.text
            color: modelData.color
            font.family: Theme.font
            font.pixelSize: Math.round(132 * root.scale_)
            font.weight: Font.Bold
          }
        }
      }

      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatDate(clock.date, "dddd, d MMMM")
        color: Theme.fg4
        font.family: Theme.font
        font.pixelSize: Math.round(22 * root.scale_)
        font.letterSpacing: 1
      }
    }

    // ── volume / brightness / toggles (Osd.qml can't show over the lock) ────
    Rectangle {
      id: osd
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.top: clockBlock.bottom
      anchors.topMargin: 28
      width: Math.max(260, osdLabel.implicitWidth + 2 * (15 + Theme.border))
      height: osdLabel.implicitHeight + 2 * (10 + Theme.border)
      color: Theme.barBg
      opacity: Osd.shown && !root.preview ? 1 : 0    // the preview has the real one
      visible: opacity > 0
      Behavior on opacity { NumberAnimation { duration: 150 } }

      Rectangle {
        x: Theme.border
        y: Theme.border
        height: parent.height - 2 * Theme.border
        width: Osd.value < 0 ? 0 : (parent.width - 2 * Theme.border) * Math.min(Osd.value, 100) / 100
        color: Theme.bg2
        Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
      }
      Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.width: Theme.border
        border.color: Theme.yellow
      }
      Text {
        id: osdLabel
        anchors.centerIn: parent
        text: Osd.text
        textFormat: Text.PlainText
        color: Theme.fg1
        font.family: Theme.font
        font.pixelSize: Theme.textMd
        font.bold: true
        renderType: Text.NativeRendering
      }
    }

    // ── the password ────────────────────────────────────────────────────────
    Column {
      id: auth
      anchors.horizontalCenter: parent.horizontalCenter
      y: parent.height * 0.52
      spacing: 10

      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: "\u{f0004}  " + Lock.user
        color: Theme.fg4
        font.family: Theme.font
        font.pixelSize: Theme.textMd
        renderType: Text.NativeRendering
      }

      Item {
        id: field
        width: 360
        height: 52
        transform: Translate { id: shake }

        readonly property color accent: Lock.unlocking ? Theme.greenB
          : Lock.checking ? Theme.aquaB
          : Lock.messageIsError ? Theme.redB
          : Lock.buffer !== "" ? Theme.yellowB
          : Theme.bg2

        Rectangle {
          anchors.fill: parent
          color: Theme.barBg
          border.width: Theme.border
          border.color: field.accent
          Behavior on border.color { ColorAnimation { duration: 150 } }
        }

        Text {
          x: 16
          anchors.verticalCenter: parent.verticalCenter
          text: Lock.unlocking ? "\u{f0fc6}" : "\u{f033e}"          // 󰿆 / 󰌾
          color: field.accent === Theme.bg2 ? Theme.fg4 : field.accent
          font.family: Theme.font
          font.pixelSize: Theme.iconSm
          renderType: Text.NativeRendering
          Behavior on color { ColorAnimation { duration: 150 } }
        }

        // one square per character, popping in as you type
        Row {
          id: dots
          anchors.centerIn: parent
          spacing: 7
          Repeater {
            model: Math.min(Lock.buffer.length, 18)
            Rectangle {
              width: 9
              height: 9
              color: Theme.fg1
              scale: 0
              Component.onCompleted: scale = 1
              Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }
            }
          }
          // while PAM checks, the dots breathe
          SequentialAnimation on opacity {
            running: Lock.checking
            loops: Animation.Infinite
            NumberAnimation { to: 0.3; duration: 400; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 400; easing.type: Easing.InOutSine }
            onRunningChanged: if (!running) dots.opacity = 1
          }
        }

        Text {
          anchors.centerIn: parent
          visible: Lock.buffer === "" && !Lock.checking && !Lock.unlocking
          text: "password"
          color: Theme.gray
          font.family: Theme.font
          font.pixelSize: Theme.textMd
          renderType: Text.NativeRendering
        }

        // keyboard layout (SUPER + Space switches it here too)
        Rectangle {
          anchors.right: parent.right
          anchors.rightMargin: 10
          anchors.verticalCenter: parent.verticalCenter
          visible: Lock.layout !== ""
          width: layoutText.implicitWidth + 14
          height: 22
          color: Theme.bg1
          Text {
            id: layoutText
            anchors.centerIn: parent
            text: Lock.layout
            color: Theme.fg4
            font.family: Theme.font
            font.pixelSize: Theme.textXs
            font.bold: true
            renderType: Text.NativeRendering
          }
        }

        SequentialAnimation {
          id: shakeAnim
          NumberAnimation { target: shake; property: "x"; to: -12; duration: 45 }
          NumberAnimation { target: shake; property: "x"; to: 10; duration: 70 }
          NumberAnimation { target: shake; property: "x"; to: -6; duration: 60 }
          NumberAnimation { target: shake; property: "x"; to: 3; duration: 50 }
          NumberAnimation { target: shake; property: "x"; to: 0; duration: 40 }
        }
        Connections {
          target: Lock
          function onRejected() { shakeAnim.restart() }
        }
      }

      // what's going on, always one line high so nothing jumps
      Text {
        width: field.width
        height: 18
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: Lock.unlocking ? "welcome back"
            : Lock.checking ? "checking…"
            : Lock.message !== "" ? Lock.message + (Lock.messageIsError && Lock.failures > 1 ? "  ·  " + Lock.failures + " tries" : "")
            : root.preview ? "preview · Enter checks the password · Esc closes"
            : "Enter unlocks · Esc clears"
        color: Lock.unlocking ? Theme.greenB
             : Lock.checking ? Theme.aquaB
             : Lock.messageIsError ? Theme.redB
             : Lock.message !== "" ? Theme.fg4
             : Theme.bg4
        font.family: Theme.font
        font.pixelSize: Theme.textSm
        renderType: Text.NativeRendering
      }
    }

    // ── Spotify ─────────────────────────────────────────────────────────────
    // Spotify only reports the position when asked
    Timer {
      running: Media.playing
      repeat: true
      interval: 1000
      onTriggered: Media.player.positionChanged()
    }

    Rectangle {
      id: media
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.top: auth.bottom
      anchors.topMargin: 36
      width: field.width
      height: 76
      color: Theme.barBg
      visible: Media.active
      clip: true

      // accent line along the top, orange like the panel's Spotify card
      Rectangle { width: parent.width; height: Theme.border; color: Theme.orange }

      Rectangle {
        id: cover
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 56
        height: 56
        color: Theme.bg2
        Text {
          anchors.centerIn: parent
          visible: art.status !== Image.Ready
          text: "\u{f075a}"
          color: Theme.bg4
          font.family: Theme.font
          font.pixelSize: Theme.iconLg
          renderType: Text.NativeRendering
        }
        Image {
          id: art
          anchors.fill: parent
          source: Media.player?.trackArtUrl ?? ""
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          sourceSize.width: 112
          sourceSize.height: 112
        }
      }

      Column {
        anchors.left: cover.right
        anchors.leftMargin: 12
        anchors.right: controls.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        Text {
          width: parent.width
          text: Media.player?.trackTitle ?? ""
          elide: Text.ElideRight
          color: Theme.fg0
          font.family: Theme.font
          font.pixelSize: Theme.textMd
          font.bold: true
          renderType: Text.NativeRendering
        }
        Text {
          width: parent.width
          text: Media.player?.trackArtist ?? ""
          elide: Text.ElideRight
          color: Theme.fg4
          font.family: Theme.font
          font.pixelSize: Theme.textSm
          renderType: Text.NativeRendering
        }
        Text {
          visible: (Media.player?.length ?? 0) > 0
          text: Media.time(Media.player?.position ?? 0) + " / " + Media.time(Media.player?.length ?? 0)
          color: Theme.gray
          font.family: Theme.font
          font.pixelSize: Theme.textXs
          renderType: Text.NativeRendering
        }
      }

      Row {
        id: controls
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Repeater {
          model: [
            { icon: "\u{f04ae}", act: () => Media.player.previous() },
            { icon: Media.playing ? "\u{f03e4}" : "\u{f040a}", act: () => Media.player.togglePlaying(), big: true },
            { icon: "\u{f04ad}", act: () => Media.player.next() },
          ]
          Rectangle {
            required property var modelData
            width: 32
            height: 32
            color: mediaMouse.containsMouse ? Theme.bg2 : "transparent"
            Text {
              anchors.centerIn: parent
              text: parent.modelData.icon
              color: parent.modelData.big ? Theme.orangeB : Theme.fg1
              font.family: Theme.font
              font.pixelSize: parent.modelData.big ? Theme.iconLg : Theme.iconSm
              renderType: Text.NativeRendering
            }
            MouseArea {
              id: mediaMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: parent.modelData.act()
            }
          }
        }
      }

      // progress along the bottom
      Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 2
        color: Theme.bg2
        Rectangle {
          height: parent.height
          width: (Media.player?.length ?? 0) > 0
                 ? Math.min(1, Media.player.position / Media.player.length) * parent.width : 0
          color: Theme.orangeB
        }
      }
    }

    // ── bottom left: battery · notifications · since when ──────────────────
    Row {
      anchors.left: parent.left
      anchors.bottom: parent.bottom
      anchors.margins: 24
      spacing: 18

      Repeater {
        model: [
          { show: Power.present, icon: Power.icon, text: Power.capacity + "%",
            color: Power.critical ? Theme.redB : Power.warning ? Theme.yellowB : Theme.blueB },
          { show: Notifs.history.length > 0, icon: "\u{f009a}", text: String(Notifs.history.length),
            color: Notifs.dnd ? Theme.orangeB : Theme.fg4 },
          { show: true, icon: "\u{f033e}", text: "since " + Qt.formatTime(Lock.since, "HH:mm"),
            color: Theme.gray },
        ]
        Row {
          required property var modelData
          visible: modelData.show
          spacing: 7
          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: parent.modelData.icon
            color: parent.modelData.color
            font.family: Theme.font
            font.pixelSize: Theme.iconSm
            renderType: Text.NativeRendering
          }
          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: parent.modelData.text
            color: Theme.fg4
            font.family: Theme.font
            font.pixelSize: Theme.textMd
            renderType: Text.NativeRendering
          }
        }
      }
    }

    // ── bottom right: suspend · reboot · shut down (click twice) ───────────
    property string asking: ""
    Timer { id: askTimeout; interval: 4000; onTriggered: content.asking = "" }

    Row {
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      anchors.margins: 24
      spacing: 6

      Repeater {
        model: [
          { key: "suspend",  icon: "\u{f04b2}", title: "Suspend",   cmd: ["systemctl", "suspend"] },
          { key: "reboot",   icon: "\u{f0709}", title: "Reboot",    cmd: ["systemctl", "reboot"] },
          { key: "shutdown", icon: "\u{f0425}", title: "Shut down", cmd: ["systemctl", "poweroff"] },
        ]
        Rectangle {
          id: button
          required property var modelData
          readonly property bool asking: content.asking === modelData.key
          width: 40
          height: 40
          color: asking ? Qt.rgba(251 / 255, 73 / 255, 52 / 255, 0.2)
               : powerMouse.containsMouse ? Theme.bg1 : Theme.barBg
          border.width: asking ? Theme.border : 0
          border.color: Theme.redB

          Text {
            anchors.centerIn: parent
            text: button.modelData.icon
            color: button.asking ? Theme.redB : powerMouse.containsMouse ? Theme.fg1 : Theme.fg4
            font.family: Theme.font
            font.pixelSize: Theme.iconSm
            renderType: Text.NativeRendering
          }

          // the name above the button on hover; "Sure?" after the first click
          Rectangle {
            anchors.bottom: parent.top
            anchors.bottomMargin: 6
            anchors.right: parent.right
            visible: powerMouse.containsMouse || button.asking
            width: tipText.implicitWidth + 16
            height: 24
            color: Theme.barBg
            Text {
              id: tipText
              anchors.centerIn: parent
              text: button.asking ? button.modelData.title + "? Click again" : button.modelData.title
              color: button.asking ? Theme.redB : Theme.fg1
              font.family: Theme.font
              font.pixelSize: Theme.textSm
              renderType: Text.NativeRendering
            }
          }

          MouseArea {
            id: powerMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              if (button.asking) {
                content.asking = ""
                Quickshell.execDetached(button.modelData.cmd)
              } else {
                content.asking = button.modelData.key
                askTimeout.restart()
              }
              root.forceActiveFocus()
            }
          }
        }
      }
    }
  }
}
