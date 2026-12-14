import QtQuick
import QtQuick.Shapes
import qs.Commons

Item {
  id: portrait

  required property color tint
  required property url source
  readonly property real cut: Style.space(10)
  readonly property real bracket: Style.space(9)
  readonly property real offset: 3

  implicitWidth: Style.space(62)
  implicitHeight: implicitWidth

  Image {
    id: photo
    anchors.fill: parent
    source: portrait.source
    sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
    visible: false
  }

  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      fillItem: photo
      strokeWidth: -1
      PathPolyline {
        path: [Qt.point(0, 0), Qt.point(portrait.width, 0),
          Qt.point(portrait.width, portrait.height - portrait.cut),
          Qt.point(portrait.width - portrait.cut, portrait.height),
          Qt.point(0, portrait.height), Qt.point(0, 0)]
      }
    }
  }

  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      strokeWidth: 1
      strokeColor: portrait.tint
      fillColor: "transparent"
      id: topBracket
      readonly property real edge: 0.5 - portrait.offset
      PathPolyline {
        path: [Qt.point(topBracket.edge, topBracket.edge + portrait.bracket),
          Qt.point(topBracket.edge, topBracket.edge), Qt.point(topBracket.edge + portrait.bracket, topBracket.edge)]
      }
    }

    ShapePath {
      strokeWidth: 1
      strokeColor: portrait.tint
      fillColor: "transparent"
      id: bottomBracket
      readonly property real right: portrait.width + portrait.offset - 0.5
      readonly property real bottom: portrait.height + portrait.offset - 0.5
      PathPolyline {
        path: [Qt.point(bottomBracket.right, bottomBracket.bottom - portrait.bracket),
          Qt.point(bottomBracket.right, bottomBracket.bottom), Qt.point(bottomBracket.right - portrait.bracket, bottomBracket.bottom)]
      }
    }
  }
}
