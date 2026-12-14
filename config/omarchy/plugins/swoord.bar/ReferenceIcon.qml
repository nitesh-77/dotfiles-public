import QtQuick
import QtQuick.Shapes

Item {
  id: icon

  required property string kind
  required property color ink
  property bool muted: false

  Shape {
    width: 16
    height: 16
    anchors.centerIn: parent
    scale: Math.min(parent.width / width, parent.height / height)
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      strokeWidth: icon.kind === "wifi" ? 1.75 : 1.25
      strokeColor: icon.ink
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      joinStyle: ShapePath.RoundJoin

      PathSvg {
        path: {
          switch (icon.kind) {
          case "wifi":
            return "M 0.95 6.05 C 4.9 2.1 11.1 2.1 15.05 6.05"
              + " M 3.18 8.27 Q 8 3.7 12.82 8.27 M 5.42 10.5 Q 8 8.02 10.58 10.5"
          case "audio":
            return icon.muted ? "M 10.6 6 L 14.3 10 M 14.3 6 L 10.6 10"
              : "M 10.1 5.35 Q 12.55 8 10.1 10.65 M 12.3 3.4 Q 16.52 8 12.3 12.6"
          default:
            return "M 11.5 6.8 H 13.2 A 1.65 1.65 0 0 1 13.2 10.1 H 11.5"
              + " M 5.9 5.1 C 6.1 3.5 4.15 3.75 4.4 2.05 M 8.85 4.5 C 9.05 3.1 7.3 3.15 7.65 1.75"
          }
        }
      }
    }

    ShapePath {
      strokeWidth: -1
      fillColor: icon.ink

      PathSvg {
        path: {
          switch (icon.kind) {
          case "wifi":
            return "M 6.86 12.9 A 1.14 1.14 0 1 0 9.14 12.9 A 1.14 1.14 0 1 0 6.86 12.9 Z"
          case "audio":
            return "M 1.25 5.85 H 4.2 L 8.22 2.6 V 13.4 L 4.2 10.15 H 1.25 Q 0.8 10.15 0.8 9.7 V 6.3 Q 0.8 5.85 1.25 5.85 Z"
          default:
            return "M 2.12 6.35 H 11.95 V 10.75 Q 11.95 13.18 9.6 13.18 H 4.44 Q 2.12 13.18 2.12 10.75 Z"
          }
        }
      }
    }
  }
}
