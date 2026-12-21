pragma Singleton
// Media.qml — the player the settings panel and the lock screen show:
// Spotify only (browser video, mpv … are left alone).

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
  readonly property MprisPlayer player: {
    for (const p of Mpris.players.values)
      if (p.dbusName === "org.mpris.MediaPlayer2.spotify") return p
    return null
  }
  readonly property bool playing: player?.playbackState === MprisPlaybackState.Playing
  readonly property bool active: player !== null && (player.trackTitle ?? "") !== ""

  // 75 → "1:15"
  function time(s) {
    s = Math.max(0, Math.floor(s))
    return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
  }
}
