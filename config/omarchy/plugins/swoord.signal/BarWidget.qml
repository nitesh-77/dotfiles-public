import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "swoord.signal"

  readonly property var mediaPlayers: Mpris.players.values
  readonly property var players: mediaPlayers.filter(hasMedia)
  readonly property var player: players.find(source => source.isPlaying)
    || players.find(source => source.playbackState === MprisPlaybackState.Paused)
    || players[0] || null
  readonly property string sourceName: nameFor(player)
  readonly property string title: player?.trackTitle || (player ? sourceName : "SIGNAL")
  readonly property string artUrl: player?.trackArtUrl || ""
  readonly property string appIcon: iconFor(player)
  readonly property bool playing: player?.isPlaying === true
  readonly property string playbackState: stateFor(player)
  readonly property color foreground: bar ? bar.barForeground : Color.foreground
  readonly property color accent: "#00f0ff"
  readonly property bool opened: popup.open
  property bool popoutSwitchClosing: false

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  function hasMedia(source) {
    return source && (source.playbackState !== MprisPlaybackState.Stopped || source.trackTitle || source.trackArtist)
  }

  function nameFor(source) {
    return source?.identity || source?.desktopEntry || "Media player"
  }

  function stateFor(source) {
    if (!source) return ""
    if (source.isPlaying) return "Playing"
    return source.playbackState === MprisPlaybackState.Paused ? "Paused" : "Stopped"
  }

  function iconFor(source) {
    const app = source?.desktopEntry || source?.identity
    if (!app) return ""
    const entry = DesktopEntries.heuristicLookup(app)
    return Quickshell.iconPath(entry?.icon || app, "audio-x-generic")
  }

  function open() { popup.open = true }
  function close() { popup.open = false }

  function closeForPopoutSwitch() {
    popoutSwitchClosing = true
    close()
    Qt.callLater(() => { root.popoutSwitchClosing = false })
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    fixedWidth: root.vertical ? root.barSize : chip.implicitWidth + Style.space(14)
    fixedHeight: root.barSize
    hasVisualContent: true
    labelVisible: false
    tooltipText: root.player
      ? [root.player.trackTitle, root.player.trackArtist, root.sourceName, root.playbackState].filter(Boolean).join(" · ")
      : "Signal · Now Playing"

    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton) {
        if (root.opened) root.close()
        else root.open()
      }
    }

    Row {
      id: chip
      anchors.centerIn: parent
      spacing: Style.space(5)

      Rectangle {
        visible: !root.vertical && root.player !== null
        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: Style.space(8)
        color: root.playing ? root.accent : Qt.alpha(root.foreground, 0.32)
      }

      Artwork {
        visible: root.player !== null || root.vertical
        anchors.verticalCenter: parent.verticalCenter
        width: Style.space(15)
        height: width
        artwork: root.artUrl
        appIcon: root.appIcon
        foreground: root.foreground
        placeholderSize: Style.font.body
        crop: true
      }

      Text {
        visible: !root.vertical
        width: Math.min(implicitWidth, Style.space(160))
        anchors.verticalCenter: parent.verticalCenter
        text: root.title
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: root.opened ? root.accent : root.foreground
        font.family: root.bar ? root.bar.fontFamily : Style.font.family
        font.pixelSize: Style.font.body
      }

      Text {
        visible: !root.vertical
        anchors.verticalCenter: parent.verticalCenter
        text: root.opened ? "▴" : "▾"
        color: root.opened ? root.accent : root.foreground
        font.family: root.bar ? root.bar.fontFamily : Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
    }
  }

  SignalPanel {
    id: popup
    host: root
    owner: root
    anchorItem: button
    bar: root.bar
  }
}
