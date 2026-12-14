import QtQuick

Text {
  id: display

  required property string displayFont
  required property var colors
  property bool chromatic: false
  property bool cyanHalo: false

  textFormat: Text.PlainText
  color: colors.ink
  font.family: displayFont
  font.weight: Font.Bold
  font.letterSpacing: 1.5

  layer.enabled: cyanHalo
  layer.effect: HudGlow { tint: display.colors.accent }

  Repeater {
    model: display.chromatic ? [display.colors.critical, display.colors.accent] : []

    Text {
      required property int index
      required property color modelData

      x: index === 0 ? -1 : 1
      z: -1
      text: display.text
      textFormat: Text.PlainText
      font: display.font
      color: modelData
      opacity: 0.15
    }
  }
}
