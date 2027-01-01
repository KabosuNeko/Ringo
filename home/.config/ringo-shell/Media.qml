pragma Singleton
import Quickshell
import Quickshell.Services.Mpris
import QtQuick
import "media.js" as MediaLogic

// The player the media card and the media IPC act on, over Quickshell's MPRIS service.
Singleton {
  id: root

  // the position only advances while someone looks at it (the control center)
  property bool active: false

  property var lastPlayer: null
  property var chosen: null // picked on the media card
  // what the card offers to pick from
  readonly property var choices: Mpris.players.values.filter(p => p.isPlaying || p.playbackState === MprisPlaybackState.Paused)
  readonly property var player: {
    const players = Mpris.players.values.map(p => ({
      player: p,
      isPlaying: p.isPlaying,
      paused: p.playbackState === MprisPlaybackState.Paused
    }))
    const entry = p => players.find(e => e.player === p) || null
    const picked = MediaLogic.pickPlayer(players, entry(root.lastPlayer), entry(root.chosen))
    return picked ? picked.player : null
  }
  // deferred: writing lastPlayer inside the change would re-run the binding above
  onPlayerChanged: if (player) Qt.callLater(() => root.lastPlayer = root.player)

  readonly property bool playing: player !== null && player.isPlaying
  readonly property bool hasPlayer: player !== null
      && (player.isPlaying || player.playbackState === MprisPlaybackState.Paused)
  readonly property string track: player ? player.trackTitle : ""
  readonly property string artist: player ? player.trackArtist : ""
  readonly property string artUrl: player
      ? MediaLogic.artUrl(player.trackArtUrl, player.metadata["xesam:url"]) : ""
  readonly property real polledPosition: player ? player.position : 0
  // Firefox drops mpris:length now and then mid-track; keep the last one it gave
  readonly property real reportedLength: player && player.lengthSupported ? player.length : 0
  property real lastLength: 0
  onReportedLengthChanged: if (reportedLength > 0) lastLength = reportedLength
  onTrackChanged: lastLength = reportedLength
  readonly property real polledLength: reportedLength > 0 ? reportedLength : lastLength
  readonly property real progress: polledLength > 0 ? Math.min(1, polledPosition / polledLength) : 0

  function playPause(): void { if (player && player.canTogglePlaying) player.togglePlaying() }
  function next(): void { if (player && player.canGoNext) player.next() }
  function prev(): void { if (player && player.canGoPrevious) player.previous() }
  function stop(): void { if (player) player.stop() }
  function seek(seconds: real): void { if (player && player.canSeek) player.position = seconds }

  // MprisPlayer.position is only re-read when positionChanged() is emitted
  Timer {
    interval: 500
    repeat: true
    running: root.active && root.playing
    onTriggered: root.player.positionChanged()
  }
}
