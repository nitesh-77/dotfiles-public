import QtQuick
import QtQuick.Effects

MultiEffect {
  required property color tint

  shadowEnabled: true
  shadowColor: tint
  shadowOpacity: 0.37
  shadowBlur: 0.65
  blurMax: 8
  shadowHorizontalOffset: 0
  shadowVerticalOffset: 0
}
