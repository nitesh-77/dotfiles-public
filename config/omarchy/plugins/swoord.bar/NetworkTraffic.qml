import QtQuick
import QtQuick.Shapes
import Quickshell.Io
import qs.Commons
import qs.Ui
import "../swoord.system/Telemetry.js" as Metrics

WidgetButton {
  id: meter

  required property Item networkPanel
  readonly property color uploadColor: "#ffa12b"
  readonly property color downloadColor: "#43abe4"
  readonly property int samples: 24
  property string iface: ""
  property var previousCounters: null
  property double previousTime: 0
  property var transfer: null
  property var history: []
  readonly property real peak: {
    const peaks = Metrics.trafficPeaks(history)
    return Math.max(1024, peaks[0], peaks[1])
  }

  labelVisible: false
  hasVisualContent: true
  tooltipText: iface ? iface + " · Download " + Metrics.speed(transfer?.[0])
    + " · Upload " + Metrics.speed(transfer?.[1]) : "Network · No active route"

  onPressed: function(button) {
    if (networkPanel.opened) networkPanel.close()
    else networkPanel.open()
  }

  component CounterFile: FileView {
    preload: false
    blockAllReads: true
    printErrors: false

    function sample() {
      reload()
      return text()
    }
  }

  CounterFile { id: routes; path: "/proc/net/route" }
  CounterFile { id: routes6; path: "/proc/net/ipv6_route" }
  CounterFile { id: counters; path: "/proc/net/dev" }

  function sample() {
    const device = Metrics.defaultRoute(routes.sample(), "") || Metrics.defaultRoute("", routes6.sample())
    const current = device ? Metrics.networkCounters(counters.sample(), device) : null
    const now = Date.now()
    transfer = device === iface ? Metrics.rates(previousCounters, current, (now - previousTime) / 1000) : null
    if (!transfer) history = []
    else history = history.slice(1 - samples).concat([transfer])
    iface = device
    previousCounters = current
    previousTime = now
  }

  Timer {
    running: meter.visible
    triggeredOnStart: true
    repeat: true
    interval: 1000
    onTriggered: meter.sample()
  }

  Row {
    anchors.fill: parent
    anchors.rightMargin: Style.space(6)
    spacing: Style.space(7)

    Shape {
      id: trace

      readonly property real floorY: height - 2

      width: Math.max(0, parent.width - labels.width - parent.spacing)
      height: Math.min(parent.height, Style.space(18))
      anchors.verticalCenter: parent.verticalCenter
      preferredRendererType: Shape.CurveRenderer

      function points(channel) {
        const first = meter.samples - meter.history.length
        const step = Math.max(0, width - 2) / (meter.samples - 1)
        const result = meter.history.map((pair, index) =>
          Qt.point(1 + (first + index) * step, floorY - pair[channel] / meter.peak * (floorY - 1)))
        if (result.length === 1) result.unshift(Qt.point(Math.max(0, result[0].x - 2), result[0].y))
        return result
      }

      ShapePath {
        strokeWidth: 1
        strokeColor: Qt.alpha(meter.foreground, 0.22)
        fillColor: "transparent"
        PathPolyline { path: [Qt.point(1, trace.floorY), Qt.point(trace.width - 1, trace.floorY)] }
      }
      ShapePath {
        strokeWidth: 1.35
        strokeColor: meter.downloadColor
        fillColor: "transparent"
        PathPolyline { path: trace.points(0) }
      }
      ShapePath {
        strokeWidth: 1.35
        strokeColor: meter.uploadColor
        fillColor: "transparent"
        PathPolyline { path: trace.points(1) }
      }
    }

    Column {
      id: labels

      width: Style.space(77)
      anchors.verticalCenter: parent.verticalCenter

      Repeater {
        model: [
          { label: "↑ " + Metrics.speed(meter.transfer?.[1]), shade: meter.uploadColor },
          { label: "↓ " + Metrics.speed(meter.transfer?.[0]), shade: meter.downloadColor }
        ]

        Text {
          required property var modelData
          width: labels.width
          height: Style.space(11)
          verticalAlignment: Text.AlignVCenter
          horizontalAlignment: Text.AlignRight
          text: modelData.label
          color: modelData.shade
          font.family: "JetBrainsMono Nerd Font"
          font.pixelSize: Style.space(10)
          renderType: Text.NativeRendering
        }
      }
    }
  }
}
