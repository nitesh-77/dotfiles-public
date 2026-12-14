import QtQuick
import QtQuick.Layouts
import qs.Commons

Item {
  id: header

  required property string title
  required property string displayFont
  required property var colors
  property string stamp: ""

  readonly property int gap: Style.space(6)
  readonly property real stampWidth: stamp !== "" ? kanji.implicitWidth + gap : 0

  Layout.fillWidth: stamp === ""
  implicitWidth: titleLabel.x + titleLabel.implicitWidth + stampWidth
  implicitHeight: Math.max(marker.height, titleLabel.implicitHeight, kanji.visible ? kanji.implicitHeight : 0)

  Rectangle {
    id: marker
    anchors.verticalCenter: parent.verticalCenter
    width: 2
    height: Style.space(12)
    color: header.colors.critical
  }

  HudDisplay {
    id: titleLabel
    x: marker.width + header.gap
    width: Math.max(0, Math.min(implicitWidth, header.width - x - header.stampWidth))
    anchors.verticalCenter: parent.verticalCenter
    text: header.title
    displayFont: header.displayFont
    colors: header.colors
    font.pixelSize: Style.space(16)
    font.weight: Font.DemiBold
    elide: Text.ElideRight
  }

  Text {
    id: kanji
    x: titleLabel.x + titleLabel.width + header.gap
    anchors.verticalCenter: parent.verticalCenter
    visible: header.stamp !== ""
    text: "// " + header.stamp
    color: header.colors.ink
    opacity: 0.30
    font.family: "Noto Sans CJK JP"
    font.pixelSize: Style.space(10)
  }
}
