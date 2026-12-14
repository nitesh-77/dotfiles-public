import QtQuick
import QtQuick.Shapes
import "Telemetry.js" as Metrics

Item {
  id: root

  required property var colors
  property var single: []
  property var paired: null
  property bool mirror: false
  property bool showScale: false

  readonly property int samples: 60
  readonly property bool throughput: paired !== null
  readonly property real inset: showScale ? (throughput ? 72 : 32) : 0
  readonly property real edge: 6
  readonly property real axis: mirror ? height / 2 : height - edge
  readonly property real amplitude: Math.max(0, axis - edge)
  readonly property var levels: mirror ? [1, 0.5, 0, -0.5, -1] : [1, 0.5, 0]
  readonly property var upper: paths(0)
  readonly property var second: throughput ? paths(1) : []
  readonly property real peak: {
    if (!throughput) return 1
    const peaks = Metrics.trafficPeaks(paired)
    return 2 ** Math.ceil(Math.log2(Math.max(1024, peaks[0], peaks[1])))
  }

  function paths(side) {
    const values = throughput ? paired : single
    const segments = []
    const spacing = Math.max(0, width - inset - 2) / (samples - 1)
    const start = inset + 1 + (samples - values.length) * spacing
    let segment = []
    function finishSegment() {
      if (segment.length === 1) {
        const sample = segment[0]
        segment.unshift(Qt.point(Math.max(inset, sample.x - 3), sample.y))
      }
      if (segment.length > 1) segments.push(segment)
      segment = []
    }
    for (let i = 0; i < values.length; i++) {
      const value = throughput ? values[i]?.[side] : values[i]
      if (!Number.isFinite(value)) {
        finishSegment()
        continue
      }
      const y = axis + (mirror && side === 1 ? 1 : -1) * Math.min(value / peak, 1) * amplitude
      segment.push(Qt.point(start + i * spacing, y))
    }
    finishSegment()
    return segments
  }

  function tickLabel(level) {
    if (!throughput) return Math.abs(level * 100) + "%"
    return level === 0 ? "0" : Metrics.speed(Math.abs(level) * peak).replace(".0 ", " ")
  }

  function area(segments) {
    return segments.map(segment => {
      const first = segment[0]
      const last = segment[segment.length - 1]
      return [...segment, Qt.point(last.x, axis), Qt.point(first.x, axis), first]
    })
  }

  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      strokeWidth: 1
      strokeColor: Qt.alpha(root.colors.line, 0.64)
      strokeStyle: ShapePath.DashLine
      dashPattern: [1, 4]
      fillColor: "transparent"
      PathMultiline {
        paths: root.levels.map(value => {
          const y = root.axis - root.amplitude * value
          return [Qt.point(root.inset, y), Qt.point(root.width, y)]
        })
      }
    }

    ShapePath {
      strokeWidth: -1
      fillColor: Qt.alpha(root.colors.accent, 0.17)
      PathMultiline { paths: root.area(root.upper) }
    }
    ShapePath {
      strokeWidth: -1
      fillColor: Qt.alpha(root.colors.cache, 0.19)
      PathMultiline { paths: root.area(root.second) }
    }
    ShapePath {
      strokeWidth: 1.25
      strokeColor: root.colors.accent
      fillColor: "transparent"
      PathMultiline { paths: root.upper }
    }
    ShapePath {
      strokeWidth: 1.25
      strokeColor: root.colors.cache
      fillColor: "transparent"
      PathMultiline { paths: root.second }
    }
  }

  Repeater {
    model: root.showScale ? root.levels : []

    Text {
      required property real modelData
      y: root.axis - root.amplitude * modelData - height / 2
      text: root.tickLabel(modelData)
      color: root.colors.quiet
      font.family: "JetBrainsMono Nerd Font"
      font.pixelSize: 9
    }
  }
}
