import QtQuick
import QtQuick.Shapes
import qs.Commons

Item {
  id: meter

  required property real fraction
  required property bool pluggedIn
  required property bool showPercentage
  required property string textFont

  readonly property int percent: Math.round(100 * Math.max(0, Math.min(1, fraction)))
  readonly property color accent: pluggedIn ? "#58e8f5"
    : percent <= 20 ? "#ff6677" : percent <= 40 ? "#f4b966" : "#76d6a4"

  implicitWidth: Style.space(36)
  implicitHeight: Style.space(16)

  Rectangle {
    id: casing
    anchors.left: parent.left
    width: parent.width - Style.space(3)
    height: parent.height
    radius: Style.space(3)
    color: "#101c22"
    border.width: 1
    border.color: meter.pluggedIn ? meter.accent : "#aebdbe"

    Rectangle {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      anchors.leftMargin: Style.space(2)
      height: Math.max(0, parent.height - Style.space(4))
      width: Math.max(0, Math.round((parent.width - Style.space(4)) * meter.percent / 100))
      radius: 1
      color: Qt.alpha(meter.accent, 0.32)
    }

    Text {
      anchors.centerIn: parent
      anchors.horizontalCenterOffset: meter.pluggedIn ? -Style.space(3) : 0
      visible: meter.showPercentage
      text: meter.percent
      color: "#f1fff8"
      font.family: meter.textFont
      font.pixelSize: Style.space(casing.width < Style.space(27) ? 9 : 10)
      font.weight: Font.DemiBold
      renderType: Text.NativeRendering
    }

    Shape {
      visible: meter.pluggedIn
      anchors.right: parent.right
      anchors.rightMargin: 2
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(7)
      height: Style.space(10)
      preferredRendererType: Shape.CurveRenderer

      ShapePath {
        fillColor: meter.accent
        strokeWidth: -1
        PathPolyline {
          path: [Qt.point(3.8, 0), Qt.point(0.6, 5.6), Qt.point(3.1, 5.6),
            Qt.point(2.5, 10), Qt.point(6.6, 3.9), Qt.point(4.0, 3.9),
            Qt.point(3.8, 0)].map(point => Qt.point(point.x * Style.space(7) / 7, point.y * Style.space(10) / 10))
        }
      }
    }
  }

  Rectangle {
    anchors.left: casing.right
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(2)
    height: Style.space(6)
    radius: 1
    color: meter.pluggedIn ? meter.accent : "#aebdbe"
  }
}
