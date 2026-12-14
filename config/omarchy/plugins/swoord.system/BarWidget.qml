import QtQuick
import QtQuick.Shapes
import Quickshell.Io
import qs.Commons
import qs.Ui
import "Telemetry.js" as Metrics

BarWidget {
  id: root

  moduleName: "swoord.system"
  property var memory: null
  readonly property var memoryFraction: memory ? memory.used / memory.total : null
  readonly property real memoryCacheFraction: memory ? memory.cached / memory.total : 0
  readonly property bool opened: popup.open
  property bool popoutSwitchClosing: false

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  function open() {
    refreshMemory()
    popup.open = true
  }

  function close() { popup.open = false }

  function closeForPopoutSwitch() {
    popoutSwitchClosing = true
    close()
    Qt.callLater(() => { root.popoutSwitchClosing = false })
  }

  function refreshMemory() {
    meminfo.reload()
    memory = Metrics.memory(meminfo.text())
  }

  FileView {
    id: meminfo
    path: "/proc/meminfo"
    preload: false
    blockAllReads: true
    printErrors: false
  }

  Timer {
    running: true
    interval: root.opened ? 1000 : 5000
    repeat: true
    onTriggered: root.refreshMemory()
  }

  Component.onCompleted: refreshMemory()

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    fixedWidth: root.vertical ? root.barSize : memoryMeter.implicitWidth + Style.space(12)
    fixedHeight: root.barSize
    hasVisualContent: true
    labelVisible: false
    tooltipText: root.memory ? "System · RAM " + Math.round(root.memoryFraction * 100) + "%"
      + " (" + Metrics.bytes(root.memory.used) + " / " + Metrics.bytes(root.memory.total) + ")" : "System"

    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton) root.opened ? root.close() : root.open()
    }

    Row {
      id: memoryMeter

      anchors.centerIn: parent
      spacing: Style.space(6)

      Item {
        anchors.verticalCenter: parent.verticalCenter
        width: Style.space(18)
        height: Style.space(14)

        Shape {
          anchors.centerIn: parent
          width: 18
          height: 14
          scale: parent.width / width
          preferredRendererType: Shape.CurveRenderer

          ShapePath {
            strokeWidth: 1
            strokeColor: button.foreground
            fillColor: "transparent"
            PathSvg {
              path: "M 0.5 2.5 H 17.5 V 10.5 H 0.5 Z"
                + " M 3.5 4.5 H 6 V 8.5 H 3.5 Z M 7.75 4.5 H 10.25 V 8.5 H 7.75 Z"
                + " M 12 4.5 H 14.5 V 8.5 H 12 Z"
                + " M 2.5 11 V 13 M 5 11 V 13 M 7.5 11 V 13 M 10.5 11 V 13 M 13 11 V 13 M 15.5 11 V 13"
            }
          }
        }
      }

      Rectangle {
        id: segments

        visible: !root.vertical
        anchors.verticalCenter: parent.verticalCenter
        width: Style.space(96)
        height: Style.space(15)
        color: "#586270"
        readonly property int usedEnd: Math.round(width * (root.memoryFraction ?? 0))
        readonly property int cacheEnd: Math.round(width * Math.min(1,
          (root.memoryFraction ?? 0) + root.memoryCacheFraction))

        Rectangle {
          width: segments.usedEnd
          height: parent.height
          color: "#318fbd"
        }
        Rectangle {
          x: segments.usedEnd
          width: segments.cacheEnd - x
          height: parent.height
          color: "#8755ad"
        }
      }
    }
  }

  SystemPanel {
    id: popup
    host: root
    owner: root
    bar: root.bar
    anchorItem: button
  }
}
