// Spotify.qml — previous / title / next, Spotify only (other players are ignored,
// like waybar's playerctl -p spotify). The title scrolls when it is longer than
// 20 characters; the tooltip has all of it. Click the title to play / pause.

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Row {
  id: root

  readonly property int maxChars: 20

  readonly property MprisPlayer player: {
    for (const p of Mpris.players.values)
      if (p.dbusName === "org.mpris.MediaPlayer2.spotify") return p
    return null
  }
  readonly property bool controls: player !== null
    && (player.playbackState === MprisPlaybackState.Playing
        || player.playbackState === MprisPlaybackState.Paused)
  readonly property string full: {
    if (!player || !player.trackTitle) return ""
    return player.trackTitle + " - " + player.trackArtist
  }

  // Marquee: the same steps as media.sh, one character every 250 ms.
  property int pos: 0
  onFullChanged: pos = 0
  readonly property bool scrolls: full.length > maxChars
  readonly property string shown: {
    if (!scrolls) return full
    const loop = full + "    " + full + "    "
    // No-break spaces: Qt leaves trailing plain spaces out of the width,
    // which would make the module twitch as the text scrolls.
    return loop.substr(pos, maxChars).replace(/ /g, "\u00a0")
  }

  Timer {
    interval: 250
    repeat: true
    running: root.scrolls && root.visible
    onTriggered: root.pos = (root.pos + 1) % (root.full.length + 4)
  }

  Module {
    visible: root.controls
    text: "\u{f04ae}"
    color: Theme.orange
    onClicked: root.player.previous()
  }

  Module {
    visible: root.full !== ""
    text: root.shown
    tip: root.full
    color: Theme.orange
    onClicked: root.player.togglePlaying()
  }

  Module {
    visible: root.controls
    text: "\u{f04ad}"
    color: Theme.orange
    onClicked: root.player.next()
  }
}
