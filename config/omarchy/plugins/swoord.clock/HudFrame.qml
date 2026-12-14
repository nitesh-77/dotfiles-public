import QtQuick
import QtQuick.Shapes
import qs.Commons

Shape {
  id: frame
  required property var colors
  required property bool opened
  property real railProgress: 0

  onOpenedChanged: {
    if (opened) {
      railProgress = 0
      drawRail.restart()
    }
  }

  NumberAnimation {
    id: drawRail
    target: frame
    property: "railProgress"
    from: 0
    to: 1
    duration: 120
    easing.type: Easing.OutCubic
  }
  preferredRendererType: Shape.CurveRenderer

  readonly property real inset: 0.5
  readonly property real topCut: Style.space(14)
  readonly property real bottomCut: Style.space(10)
  readonly property var outline: [
    Qt.point(inset, inset), Qt.point(width - inset - topCut, inset),
    Qt.point(width - inset, inset + topCut), Qt.point(width - inset, height - inset),
    Qt.point(inset + bottomCut, height - inset), Qt.point(inset, height - inset - bottomCut),
    Qt.point(inset, inset)
  ]

  ShapePath {
    fillColor: frame.colors.base
    strokeColor: Qt.rgba(1, 42 / 255, 75 / 255, 0.35)
    strokeWidth: 1
    PathPolyline { path: frame.outline }
  }

  ShapePath {
    strokeWidth: -1
    fillGradient: LinearGradient {
      x1: 0
      y1: frame.inset
      x2: 0
      y2: frame.inset + Style.space(36)
      GradientStop { position: 0; color: Qt.rgba(1, 42 / 255, 75 / 255, 0.10) }
      GradientStop { position: 1; color: Qt.rgba(1, 42 / 255, 75 / 255, 0) }
    }
    PathPolyline { path: frame.outline }
  }

  Rectangle {
    x: 1
    y: 1
    width: Math.max(0, Math.floor((frame.width - 2 - frame.topCut) * frame.railProgress))
    height: Style.space(2)
    color: frame.colors.critical
  }
}
