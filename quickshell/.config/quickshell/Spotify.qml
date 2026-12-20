// Spotify.qml — previous / title / next, Spotify only (other players are
// ignored, like waybar's playerctl -p spotify). A title wider than the box
// glides along smoothly, fading at the edges. Hover for the track, album and
// how far into it you are. Click the title to play / pause.

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Mpris

Row {
  id: root

  readonly property int boxWidth: 190      // ~20 characters, like before

  readonly property MprisPlayer player: {
    for (const p of Mpris.players.values)
      if (p.dbusName === "org.mpris.MediaPlayer2.spotify") return p
    return null
  }
  readonly property bool controls: player !== null
    && (player.playbackState === MprisPlaybackState.Playing
        || player.playbackState === MprisPlaybackState.Paused)
  readonly property bool playing: player?.playbackState === MprisPlaybackState.Playing
  readonly property string full: {
    if (!player || !player.trackTitle) return ""
    return player.trackTitle + " - " + player.trackArtist
  }

  // What played before this track, remembered here: Spotify only tells
  // quickshell about the current track (no track list over MPRIS), so the
  // next one can't be known at all.
  property var current: null          // { title, artist, album }
  property var previous: null
  onFullChanged: {
    // the title glides from the start again
    tape.x = 0
    if (glide.running) glide.restart()

    if (full === "") return
    const t = { title: player.trackTitle, artist: player.trackArtist, album: player.trackAlbum }
    if (current && current.title === t.title && current.artist === t.artist) return
    previous = current
    current = t
  }

  function time(s) {
    s = Math.max(0, Math.floor(s))
    return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
  }

  Module {
    id: prev
    visible: root.controls
    text: "\u{f04ae}"
    color: Theme.orange
    onClicked: root.player.previous()

    // Spotify's previous restarts the song when it is more than 3 s in.
    readonly property bool restarts: (root.player?.position ?? 0) > 3
    tipIcon: text
    tipAccent: Theme.orangeB
    tipTitle: restarts ? "Back to the start" : "Previous"
    tip: restarts ? (root.current?.title ?? "")
       : root.previous ? root.previous.title + "\n" + root.previous.artist
       : "Not known yet"
    tipHint: restarts ? "click again within 3 s for the previous song" : "click  previous"

    Timer {   // keep the position fresh while hovered
      interval: 500
      repeat: true
      triggeredOnStart: true
      running: prev.hovered
      onTriggered: root.player?.positionChanged()
    }
  }

  Module {
    id: title
    visible: root.full !== ""
    color: Theme.orange
    textOpacity: 0                 // the label below draws the text
    padLeft: Theme.pad
    padRight: Theme.pad
    implicitWidth: visible ? Math.min(root.boxWidth, measure.implicitWidth) + padLeft + padRight : 0

    tipIcon: "\u{f04c7}"
    tipTitle: root.player?.trackTitle ?? ""
    tipRows: {
      const r = [["Artist", root.player?.trackArtist ?? ""]]
      if (root.player?.trackAlbum) r.push(["Album", root.player.trackAlbum])
      if (root.player?.lengthSupported && root.player.length > 0)
        r.push([root.playing ? "Playing" : "Paused",
                root.time(root.player.position) + " / " + root.time(root.player.length)])
      return r
    }
    tipMeter: root.player?.lengthSupported && root.player.length > 0
              ? root.player.position / root.player.length : -1
    tipHint: "click  play / pause"
    onClicked: root.player.togglePlaying()

    // Spotify only reports the position when asked: ask while hovered.
    Timer {
      interval: 1000
      repeat: true
      triggeredOnStart: true
      running: title.hovered && root.playing
      onTriggered: root.player.positionChanged()
    }

    Text {
      id: measure
      visible: false
      text: root.full
      font.family: Theme.font
      font.pixelSize: Theme.fontSize
      font.bold: true
    }

    // The visible text: scrolls when it doesn't fit.
    Item {
      id: viewport
      x: title.padLeft
      width: title.width - title.padLeft - title.padRight
      height: parent.height
      clip: true
      readonly property bool scrolls: measure.implicitWidth > root.boxWidth
      readonly property real gap: 40

      Row {
        id: tape
        anchors.verticalCenter: parent.verticalCenter
        spacing: viewport.gap
        Repeater {
          model: viewport.scrolls ? 2 : 1
          Text {
            text: root.full
            color: Theme.orange
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.bold: true
            renderType: Text.NativeRendering
          }
        }

        NumberAnimation on x {
          id: glide
          running: viewport.scrolls && title.visible
          from: 0
          to: -(measure.implicitWidth + viewport.gap)
          duration: (measure.implicitWidth + viewport.gap) * 1000 / 32   // 32 px/s
          loops: Animation.Infinite
          onRunningChanged: if (!running) tape.x = 0
        }
      }

      // Soft edges while scrolling: the text itself fades out (an alpha mask,
      // so nothing is painted over the translucent bar).
      layer.enabled: scrolls
      layer.effect: MultiEffect {
        maskEnabled: true
        maskSource: fadeMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
      }
    }

    Item {
      id: fadeMask
      x: viewport.x
      width: viewport.width
      height: viewport.height
      visible: false
      layer.enabled: true
      readonly property real edge: 16 / Math.max(width, 1)
      Rectangle {
        anchors.fill: parent
        gradient: Gradient {
          orientation: Gradient.Horizontal
          GradientStop { position: 0; color: "transparent" }
          GradientStop { position: fadeMask.edge; color: "black" }
          GradientStop { position: 1 - fadeMask.edge; color: "black" }
          GradientStop { position: 1; color: "transparent" }
        }
      }
    }
  }


  Module {
    visible: root.controls
    text: "\u{f04ad}"
    color: Theme.orange
    onClicked: root.player.next()

    tipIcon: text
    tipAccent: Theme.orangeB
    tipTitle: "Next"
    tip: "Spotify doesn't share its queue,\nso the next song isn't known"
    tipHint: "click  next"
  }
}
