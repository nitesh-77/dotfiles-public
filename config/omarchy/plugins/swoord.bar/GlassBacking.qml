import QtQuick
import qs.Commons

Rectangle {
  id: backing

  required property color foreground
  property bool emphasized: false

  readonly property bool lightInk: foreground.r * 0.2126
    + foreground.g * 0.7152 + foreground.b * 0.0722 > 0.5

  radius: Style.space(6)
  color: lightInk
    ? Qt.rgba(0.095, 0.13, 0.18, emphasized ? 0.76 : 0.61)
    : Qt.rgba(0.82, 0.87, 0.92, emphasized ? 0.75 : 0.61)
  border.color: Qt.alpha(foreground, emphasized ? 0.31 : 0.17)
}
