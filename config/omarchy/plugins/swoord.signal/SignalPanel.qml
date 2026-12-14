import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Shapes
import Quickshell.Wayland
import qs.Commons
import "../swoord.clock" as Optics

Optics.OpticKeyboardPanel {
  id: root

  required property var host

  readonly property string displayFont: Qt.fontFamilies().includes("Rajdhani") ? "Rajdhani" : textFont
  readonly property string textFont: "JetBrainsMono Nerd Font"
  readonly property var colors: ({
    base: Qt.rgba(14 / 255, 18 / 255, 26 / 255, 0.90),
    recessed: "#0b121c", raised: "#192636", line: "#4b5b70",
    rule: Qt.rgba(1, 42 / 255, 75 / 255, 0.20),
    ink: "#edf3fa", muted: "#a5b4c5", accent: "#00f0ff", critical: "#ff2a4b"
  })

  WlrLayershell.namespace: "swoord-optic-signal"
  focusTarget: keys
  padding: 0
  borderSpec: Border.none()
  contentWidth: fittedContentWidth(Style.space(446))
  contentHeight: fittedContentHeight(header.implicitHeight + rows.implicitHeight + Style.space(40), Style.space(535))

  Shape {
    id: frame
    anchors.fill: parent
    readonly property real rightEdge: width - 0.5
    readonly property real bottomEdge: height - 0.5
    readonly property real topCut: Style.space(14)
    readonly property real bottomCut: Style.space(10)
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      fillColor: root.colors.base
      strokeColor: Qt.rgba(1, 42 / 255, 75 / 255, 0.35)
      strokeWidth: 1

      PathPolyline {
        path: [Qt.point(0.5, 0.5), Qt.point(frame.rightEdge - frame.topCut, 0.5),
          Qt.point(frame.rightEdge, 0.5 + frame.topCut), Qt.point(frame.rightEdge, frame.bottomEdge),
          Qt.point(0.5 + frame.bottomCut, frame.bottomEdge), Qt.point(0.5, frame.bottomEdge - frame.bottomCut),
          Qt.point(0.5, 0.5)]
      }
    }

    Rectangle {
      x: 1
      y: 1
      width: Math.max(0, parent.width - 2 - frame.topCut)
      height: Style.space(2)
      color: root.colors.critical
    }
  }

  Item {
    id: keys
    anchors.fill: parent
    focus: true
    Keys.onEscapePressed: root.close()

    Timer {
      running: root.open && root.host.players.some(player => player.isPlaying)
      repeat: true
      interval: 500
      onTriggered: {
        for (const player of root.host.players) {
          if (player.isPlaying && player.positionSupported) player.positionChanged()
        }
      }
    }

    Optics.HudHeader {
      id: header
      anchors.top: parent.top
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.margins: Style.space(15)
      title: "NOW PLAYING"
      displayFont: root.displayFont
      colors: root.colors
    }

    Flickable {
      id: scroll
      anchors.top: header.bottom
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      anchors.leftMargin: Style.space(15)
      anchors.rightMargin: Style.space(10)
      anchors.topMargin: Style.space(10)
      anchors.bottomMargin: Style.space(15)
      contentWidth: width
      contentHeight: rows.implicitHeight
      clip: true
      interactive: contentHeight > height
      boundsBehavior: Flickable.StopAtBounds

      Controls.ScrollBar.vertical: Controls.ScrollBar {
        policy: scroll.interactive ? Controls.ScrollBar.AsNeeded : Controls.ScrollBar.AlwaysOff
      }

      Column {
        id: rows
        width: Math.max(0, scroll.width - Style.space(5))
        spacing: Style.space(11)

        Text {
          visible: root.host.players.length === 0
          color: root.colors.muted
          font.family: root.textFont
          font.pixelSize: Style.font.bodySmall
          text: "Nothing playing"
        }

        Repeater {
          model: root.host.mediaPlayers

          PlayerRow {
            required property var modelData
            width: rows.width
            visible: root.host.hasMedia(media)
            media: modelData
            sourceName: root.host.nameFor(media)
            appIcon: root.host.iconFor(media)
            playbackState: root.host.stateFor(media)
            displayFont: root.displayFont
            textFont: root.textFont
            colors: root.colors
          }
        }
      }
    }
  }
}
