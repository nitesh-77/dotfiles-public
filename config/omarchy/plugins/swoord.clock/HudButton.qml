import QtQuick
import QtQuick.Controls as Controls
import qs.Commons

Controls.Button {
  id: control

  required property var paletteColors
  required property string textFont
  property bool framed: false
  property bool hoverCue: hovered
  property int glyphSize: Style.font.title

  implicitWidth: Style.space(25)
  implicitHeight: Style.space(26)
  padding: 0

  contentItem: Text {
    text: control.text
    textFormat: Text.PlainText
    color: !control.enabled ? control.paletteColors.muted
      : (control.activeFocus || control.hoverCue || control.highlighted ? control.paletteColors.accent : control.paletteColors.ink)
    font.family: control.textFont
    font.pixelSize: control.glyphSize
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
  }

  background: Rectangle {
    color: control.down || control.hoverCue || control.activeFocus
      ? control.paletteColors.raised : "transparent"
    border.width: control.framed || control.activeFocus || control.hoverCue ? 1 : 0
    border.color: control.activeFocus || control.hoverCue || control.highlighted
      ? control.paletteColors.accent : control.paletteColors.line
  }
}
