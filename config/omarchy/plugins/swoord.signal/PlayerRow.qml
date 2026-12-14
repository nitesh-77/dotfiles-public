import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs.Commons
import "../swoord.clock" as Optics

ColumnLayout {
  id: root

  required property var media
  required property string sourceName
  required property string appIcon
  required property string playbackState
  required property string textFont
  required property string displayFont
  required property var colors

  readonly property string title: media?.trackTitle || sourceName
  readonly property bool playing: media?.isPlaying === true
  readonly property bool hasPosition: media?.positionSupported === true
  readonly property real length: media?.lengthSupported ? media.length : 0
  readonly property bool canSeek: hasPosition && length > 0 && media?.canSeek === true
  readonly property bool canToggle: media?.canTogglePlaying === true
    || (playing ? media?.canPause === true : media?.canPlay === true)

  spacing: Style.space(10)

  function formatTime(seconds) {
    const total = Math.max(0, Math.floor(seconds))
    const minutes = Math.floor(total / 60)
    const secs = String(total % 60).padStart(2, "0")
    if (minutes < 60) return minutes + ":" + secs
    return Math.floor(minutes / 60) + ":" + String(minutes % 60).padStart(2, "0") + ":" + secs
  }

  component Label: Text {
    color: root.colors.muted
    font.family: root.textFont
    font.pixelSize: Style.font.bodySmall
    textFormat: Text.PlainText
    elide: Text.ElideRight
  }

  component Action: Optics.HudButton {
    paletteColors: root.colors
    textFont: root.textFont
    framed: true
  }

  Rectangle {
    Layout.fillWidth: true
    Layout.preferredHeight: 1
    color: root.colors.rule
  }

  RowLayout {
    Layout.fillWidth: true
    spacing: Style.space(12)

    Rectangle {
      Layout.preferredWidth: Style.space(116)
      Layout.preferredHeight: Style.space(104)
      Layout.alignment: Qt.AlignTop
      color: root.colors.recessed
      border.color: root.colors.rule

      Artwork {
        anchors.fill: parent
        anchors.margins: Style.space(4)
        artwork: root.media?.trackArtUrl || ""
        appIcon: root.appIcon
        foreground: root.colors.muted
        placeholderSize: Style.font.displayLarge
      }
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: Style.space(5)

      Optics.HudDisplay {
        Layout.fillWidth: true
        text: root.title
        colors: root.colors
        displayFont: root.displayFont
        font.pixelSize: Style.space(21)
        font.letterSpacing: 0.4
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
      }

      Label {
        Layout.fillWidth: true
        text: root.sourceName + " · " + root.playbackState
      }

      Label {
        Layout.fillWidth: true
        text: root.media?.trackArtist || root.media?.trackAlbum || ""
        visible: text !== ""
      }

      Controls.Slider {
        id: timeline
        visible: root.hasPosition && root.length > 0
        enabled: root.canSeek
        Layout.fillWidth: true
        from: 0
        to: Math.max(1, root.length)
        value: root.media && root.hasPosition ? root.media.position : 0
        live: false
        padding: 0
        implicitHeight: Style.space(14)
        Accessible.name: "Playback position"
        onMoved: if (root.canSeek) root.media.position = value

        background: Rectangle {
          x: timeline.leftPadding
          y: (timeline.height - height) / 2
          width: timeline.availableWidth
          height: Style.space(3)
          color: root.colors.raised

          Rectangle {
            width: parent.width * timeline.visualPosition
            height: parent.height
            color: root.colors.accent
          }
        }

        handle: Rectangle {
          x: timeline.leftPadding + timeline.visualPosition * Math.max(0, timeline.availableWidth - width)
          y: (timeline.height - height) / 2
          width: 4
          height: Style.space(9)
          color: root.colors.accent
          visible: timeline.enabled
        }
      }

      RowLayout {
        Layout.fillWidth: true
        visible: root.hasPosition

        Label {
          Layout.fillWidth: true
          text: root.formatTime(timeline.visible ? timeline.value : (root.media?.position || 0))
        }

        Label {
          text: root.length > 0 ? root.formatTime(root.length) : ""
        }
      }

      RowLayout {
        spacing: Style.space(6)

        Action {
          text: "󰒮"
          Accessible.name: "Previous track"
          enabled: root.media?.canGoPrevious === true
          onClicked: root.media.previous()
        }

        Action {
          text: root.playing ? "󰏤" : "󰐊"
          Accessible.name: root.playing ? "Pause" : "Play"
          enabled: root.canToggle
          onClicked: {
            if (root.media.canTogglePlaying) root.media.togglePlaying()
            else if (root.playing) root.media.pause()
            else root.media.play()
          }
        }

        Action {
          text: "󰒭"
          Accessible.name: "Next track"
          enabled: root.media?.canGoNext === true
          onClicked: root.media.next()
        }
      }
    }
  }
}
