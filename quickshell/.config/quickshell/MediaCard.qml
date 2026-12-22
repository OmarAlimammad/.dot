// MediaCard.qml — Spotify (Media.qml): cover, track, controls, the time and a
// seek bar along the bottom. In the settings panel (with cava's bars dancing
// behind) and on the lock screen.

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Rectangle {
  id: root

  property var bars: []                 // cava, 0 … 100
  property int focusIndex: -1           // the control with keyboard focus
  readonly property MprisPlayer player: Media.player
  readonly property real length: player?.length ?? 0
  readonly property real at: length > 0 ? Math.min(1, player.position / length) : 0

  readonly property var controls: [
    { icon: "\u{f04ae}", can: player?.canGoPrevious ?? false, act: () => player.previous() },
    { icon: Media.playing ? "\u{f03e4}" : "\u{f040a}", can: player?.canTogglePlaying ?? false, act: () => player.togglePlaying(), big: true },
    { icon: "\u{f04ad}", can: player?.canGoNext ?? false, act: () => player.next() },
  ]
  function act(i) { if (controls[i].can) controls[i].act() }

  implicitHeight: 92
  color: Theme.control
  radius: Theme.radius
  clip: true

  // Spotify only reports the position when asked
  Timer {
    running: Media.playing && root.visible
    repeat: true
    triggeredOnStart: true
    interval: 1000
    onTriggered: root.player?.positionChanged()
  }

  // cava behind everything
  Row {
    id: dance
    x: cover.x + cover.width + Theme.sp.md
    width: parent.width - x
    height: parent.height
    spacing: Theme.sp.xxs
    Repeater {
      model: root.bars.length
      Rectangle {
        required property int index
        width: (dance.width - (root.bars.length - 1) * dance.spacing) / root.bars.length
        height: dance.height
        color: Theme.alpha(Theme.hue.media, 0.16)
        transform: Scale {
          origin.y: dance.height
          yScale: Math.max(0.02, (root.bars[index] ?? 0) / 100 * 0.7)
        }
      }
    }
  }

  // the cover
  Rectangle {
    id: cover
    x: Theme.sp.md
    y: Math.round((root.height - Theme.line - height) / 2)
    width: root.height - 2 * Theme.sp.md
    height: width
    radius: Theme.inner(root.radius, Theme.sp.md)
    color: Theme.raised
    Icon {
      anchors.centerIn: parent
      visible: art.status !== Image.Ready
      glyph: "\u{f075a}"
      size: Theme.display
      color: Theme.textOff
    }
    Image {
      id: art
      anchors.fill: parent
      source: root.player?.trackArtUrl ?? ""
      fillMode: Image.PreserveAspectCrop
      asynchronous: true
      retainWhileLoading: true
      sourceSize.width: 2 * width
      sourceSize.height: 2 * height
      opacity: status === Image.Ready ? 1 : 0
      Behavior on opacity { Anim {} }
    }
  }

  Column {
    anchors.left: cover.right
    anchors.leftMargin: Theme.sp.md
    anchors.right: parent.right
    anchors.rightMargin: Theme.sp.md
    anchors.verticalCenter: cover.verticalCenter
    spacing: Theme.sp.xxs

    Label {
      width: parent.width
      text: root.player?.trackTitle ?? ""
      color: Theme.textHi
      font.bold: true
    }
    Label {
      width: parent.width
      text: root.player?.trackArtist ?? ""
      color: Theme.textMid
      font.pixelSize: Theme.textSm
    }

    Item {
      width: parent.width
      height: Theme.ctl.md
      Row {
        x: -Theme.sp.sm
        anchors.verticalCenter: parent.verticalCenter
        Repeater {
          model: 3
          Button {
            required property int index
            readonly property var c: root.controls[index]
            ghost: true
            raised: true
            enabled: c.can
            icon: c.icon
            iconSize: c.big ? Theme.iconLg : Theme.iconSm
            iconColor: c.big ? Theme.bright(Theme.hue.media) : Theme.textBody
            focused: root.focusIndex === index
            onClicked: root.act(index)
          }
        }
      }
      Label {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: root.length > 0
        text: Media.time(root.player?.position ?? 0) + " / " + Media.time(root.length)
        color: Theme.textLow
        font.pixelSize: Theme.textXs
      }
    }
  }

  // the seek bar along the bottom: click to jump
  MouseArea {
    id: seek
    anchors.bottom: parent.bottom
    width: parent.width
    height: Theme.sp.sm
    hoverEnabled: true
    enabled: (root.player?.canSeek ?? false) && root.length > 0
    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: e => root.player.position = e.x / width * root.length
    Rectangle {
      width: parent.width
      height: Theme.sp.xs
      y: parent.height - (seek.containsMouse ? Theme.sp.xs : Theme.line)
      Behavior on y { Anim { kind: "hover" } }
      color: Theme.track
      Rectangle {
        width: parent.width
        height: parent.height
        color: Theme.bright(Theme.hue.media)
        transform: Scale { xScale: root.at }
      }
    }
  }
}
