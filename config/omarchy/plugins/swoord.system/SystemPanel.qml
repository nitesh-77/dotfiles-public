import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Commons
import "../swoord.clock" as Optics
import "Telemetry.js" as Metrics

Optics.OpticKeyboardPanel {
  id: root

  required property var host
  readonly property string textFont: "JetBrainsMono Nerd Font"
  readonly property string displayFont: rajdhaniBold.status === FontLoader.Ready && rajdhaniSemibold.status === FontLoader.Ready
    ? rajdhaniBold.name : (Qt.fontFamilies().includes("Rajdhani") ? "Rajdhani" : textFont)
  readonly property var colors: ({
    base: Qt.rgba(14 / 255, 18 / 255, 26 / 255, 0.90),
    section: Qt.rgba(50 / 255, 63 / 255, 84 / 255, 0.11),
    line: "#4b5b70", ink: "#edf3fa", muted: "#a5b4c5", quiet: "#8393a7",
    rule: Qt.rgba(1, 42 / 255, 75 / 255, 0.20), accent: "#00f0ff", cache: "#83b7ca", critical: "#ff2a4b"
  })
  readonly property var names: ["CPU", "GPU", "MEM", "DISK", "NET"]
  readonly property var tags: ["5900HX", "RADEON / 3060", "DDR4", "NVME", telemetry.iface || "OFFLINE"]
  readonly property var usage: [telemetry.cpuLoad, telemetry.gpuLoad, host.memoryFraction,
    telemetry.disk?.fraction ?? null]
  readonly property bool diskWarning: telemetry.disk?.fraction > 0.85
  property int detail: -1

  WlrLayershell.namespace: "swoord-optic-system"
  focusTarget: keys
  padding: 0
  borderSpec: Border.none()
  contentWidth: fittedContentWidth(Style.space(574))
  contentHeight: fittedContentHeight(Style.space(466))

  readonly property FontLoader rajdhaniBold: FontLoader { source: "../swoord.clock/fonts/Rajdhani-Bold.ttf" }
  readonly property FontLoader rajdhaniSemibold: FontLoader { source: "../swoord.clock/fonts/Rajdhani-SemiBold.ttf" }

  SystemTelemetry {
    id: telemetry
    sampling: root.open
    detail: root.detail
  }

  function goBack() {
    const from = detail
    detail = -1
    Qt.callLater(() => {
      if (root.open && root.detail < 0) tiles.itemAt(from)?.forceActiveFocus(Qt.TabFocusReason)
    })
  }

  function inspect(section) {
    detail = section
    details.contentY = 0
    Qt.callLater(() => {
      if (root.open && root.detail === section) back.forceActiveFocus()
    })
  }

  function percent(value) {
    return Number.isFinite(value) ? Math.round(value * 100) + "%" : "—"
  }

  function headline(kind) {
    if (telemetry.priming && (kind === 0 || kind === 4)) return ""
    return kind === 4 ? "↓ " + Metrics.speed(telemetry.netRate?.[0]) : percent(usage[kind])
  }

  function heroLines(kind) {
    const memory = host.memory
    switch (kind) {
    case 0:
      return [["Ryzen 9 5900HX", colors.ink],
        ["PACKAGE  " + tempText(0), thermalWarning(0) ? colors.critical : colors.muted],
        ["8 CORES / 16 THREADS", colors.quiet]]
    case 1:
      return [["AMD Radeon Graphics", colors.ink],
        ["RADEON EDGE  " + tempText(1), thermalWarning(1) ? colors.critical : colors.muted],
        ["GPU MEMORY  " + Metrics.bytes(telemetry.gpuUsed) + " / " + Metrics.bytes(telemetry.gpuTotal), colors.muted],
        ["RTX 3060  " + (telemetry.rtxState || "—"), colors.quiet]]
    case 2:
      return [[Metrics.bytes(memory?.used) + " / " + Metrics.bytes(memory?.total), colors.muted],
        [Metrics.bytes(memory?.available) + " AVAILABLE", colors.quiet]]
    case 3:
      return [[Metrics.bytes(telemetry.disk?.available) + " AVAILABLE", diskWarning ? colors.critical : colors.muted],
        [telemetry.drive + " · /", colors.quiet]]
    default:
      return [[telemetry.priming ? "" : "↑ " + Metrics.speed(telemetry.netRate?.[1]), colors.cache],
        [telemetry.iface || "OFFLINE", colors.quiet]]
    }
  }

  function temperature(kind) {
    if (kind === 3) return telemetry.diskTemp
    return kind === 0 ? telemetry.cpuTemp : telemetry.gpuTemp
  }

  function thermalWarning(kind) {
    const temp = temperature(kind)
    return Number.isFinite(temp) && temp >= (kind === 0 ? 90 : 85)
  }

  function tempText(kind) {
    const temp = temperature(kind)
    return Number.isFinite(temp) ? Math.round(temp) + "°C" : "—"
  }

  function values(kind) {
    const memory = host.memory
    switch (kind) {
    case 0:
    case 1:
      return []
    case 2:
      return [
        ["ACTIVE USED", Metrics.bytes(memory?.used), colors.accent],
        ["PAGE CACHE", Metrics.bytes(memory?.cached), colors.cache],
        ["FREE", Metrics.bytes(memory?.free), colors.line],
        ["AVAILABLE", Metrics.bytes(memory?.available)], ["TOTAL", Metrics.bytes(memory?.total)],
        ["SWAP", Metrics.bytes(memory?.swapUsed) + " / " + Metrics.bytes(memory?.swapTotal)]
      ]
    case 3:
      return [
        ["USED", Metrics.bytes(telemetry.disk?.used)], ["TOTAL", Metrics.bytes(telemetry.disk?.total)],
        ["NVME TEMPERATURE", tempText(3)],
        ["READ", Metrics.speed(telemetry.diskRate?.[0]), colors.accent],
        ["WRITE", Metrics.speed(telemetry.diskRate?.[1]), colors.cache]
      ]
    default:
      return [
        ["LOCAL IP", telemetry.netAddress || "—"],
        ["SIGNAL / LINK", telemetry.netSignal
          ? (telemetry.netSignal.signal === null ? "—" : telemetry.netSignal.signal + " dBm") + "  /  " + telemetry.netSignal.link : "—"],
        ["PEAK ↓ / ↑ · 60 S", Metrics.speed(telemetry.netPeak[0]) + "  /  " + Metrics.speed(telemetry.netPeak[1])],
        ["SESSION RX / TX", Metrics.bytes(telemetry.netSession[0]) + "  /  " + Metrics.bytes(telemetry.netSession[1])]
      ]
    }
  }

  onOpenChanged: if (open) detail = -1

  component DataText: Text {
    color: root.colors.muted
    font.family: root.textFont
    font.pixelSize: Style.space(11)
    textFormat: Text.PlainText
  }

  component SectionHeader: RowLayout {
    id: section
    required property string title
    required property string tag
    spacing: Style.space(6)

    Rectangle {
      Layout.preferredWidth: 2
      Layout.preferredHeight: Style.space(11)
      color: Qt.alpha(root.colors.critical, 0.75)
    }
    Optics.HudDisplay {
      text: section.title
      displayFont: root.displayFont
      colors: root.colors
      font.pixelSize: Style.space(16)
      font.weight: Font.DemiBold
    }
    DataText {
      text: "// " + section.tag
      color: root.colors.quiet
      font.pixelSize: Style.space(9)
      font.letterSpacing: 0.35
    }
  }

  component ActionButton: Controls.AbstractButton {
    id: action
    property int textSize: Style.space(12)

    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    implicitWidth: label.implicitWidth + Style.space(14)
    implicitHeight: Style.space(21)
    Accessible.name: text

    background: Rectangle {
      color: action.hovered || action.visualFocus ? Qt.alpha(root.colors.accent, 0.10) : "transparent"
      border.width: 1
      border.color: action.hovered || action.visualFocus ? root.colors.accent : root.colors.rule
    }
    contentItem: DataText {
      id: label
      text: action.text
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      color: action.hovered || action.visualFocus ? root.colors.accent : root.colors.muted
      font.pixelSize: action.textSize
    }
  }

  component OverviewTile: Controls.AbstractButton {
    id: tile
    required property int index

    readonly property bool network: index === 4
    padding: Style.space(8)
    topPadding: Style.space(6)
    bottomPadding: Style.space(5)
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.name: root.names[index]
    onClicked: root.inspect(index)

    background: Rectangle {
      color: tile.hovered || tile.visualFocus ? Qt.alpha(root.colors.accent, 0.07) : root.colors.section
      border.width: 1
      border.color: tile.hovered || tile.visualFocus ? Qt.alpha(root.colors.accent, 0.70) : "transparent"

      Rectangle {
        visible: !tile.hovered && !tile.visualFocus
        width: parent.width
        height: 1
        color: root.colors.rule
      }
    }

    contentItem: ColumnLayout {
      spacing: Style.space(2)
      RowLayout {
        Layout.fillWidth: true
        SectionHeader {
          title: root.names[tile.index]
          tag: root.tags[tile.index]
        }
        Item { Layout.fillWidth: true }
        DataText {
          visible: tile.index < 2 && Number.isFinite(root.temperature(tile.index))
          text: root.tempText(tile.index)
          color: root.thermalWarning(tile.index) ? root.colors.critical : root.colors.muted
          padding: Style.space(3)
          Rectangle {
            anchors.fill: parent
            z: -1
            color: Qt.alpha(parent.color, 0.10)
            border.width: 1
            border.color: Qt.alpha(parent.color, 0.24)
          }
        }
        Optics.HudDisplay {
          visible: !tile.network
          text: root.headline(tile.index)
          displayFont: root.displayFont
          colors: root.colors
          color: tile.index === 3 && root.diskWarning ? root.colors.critical : root.colors.accent
          font.pixelSize: Style.space(23)
        }
      }

      Item {
        visible: !tile.network
        Layout.fillWidth: true
        Layout.fillHeight: true

        HardwareDiagram {
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.verticalCenter: parent.verticalCenter
          anchors.verticalCenterOffset: tile.index === 1 ? -Style.space(5) : 0
          width: Math.min(parent.width, Style.space([192, 220, 241, 240][kind]))
          height: Math.max(0, parent.height - (tile.index === 1 ? Style.space(11) : 0))
          kind: Math.min(3, tile.index)
          colors: root.colors
          fraction: root.usage[tile.index]
          cacheFraction: root.host.memoryCacheFraction
          threads: telemetry.threadLoads
          warning: tile.index === 3 && root.diskWarning
        }

        DataText {
          visible: tile.index === 1 && telemetry.rtxState !== ""
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          text: "RTX " + telemetry.rtxState.split(" // ")[0]
          color: root.colors.quiet
          font.pixelSize: Style.space(9)
        }
      }

      RowLayout {
        visible: tile.network
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: Style.space(14)
        HistoryTrace {
          colors: root.colors
          mirror: true
          paired: telemetry.netHistory
          Layout.fillWidth: true
          Layout.preferredWidth: Style.space(320)
          Layout.fillHeight: true
        }
        ColumnLayout {
          spacing: 0
          Layout.preferredWidth: Style.space(128)
          DataText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            text: telemetry.priming ? "" : root.headline(4)
            color: root.colors.accent
          }
          DataText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            text: telemetry.priming ? "" : "↑ " + Metrics.speed(telemetry.netRate?.[1])
            color: root.colors.cache
          }
        }
      }
    }
  }

  Optics.HudFrame {
    anchors.fill: parent
    colors: root.colors
    opened: root.open
  }

  FocusScope {
    id: keys
    anchors.fill: parent
    focus: true
    Keys.onEscapePressed: {
      if (root.detail < 0) root.close()
      else root.goBack()
    }

    ColumnLayout {
      anchors.fill: parent
      anchors.leftMargin: Style.space(16)
      anchors.rightMargin: Style.space(16)
      anchors.topMargin: Style.space(14)
      anchors.bottomMargin: Style.space(9)
      spacing: Style.space(7)

      RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: Style.space(25)
        spacing: Style.space(10)

        ActionButton {
          id: back
          visible: root.detail >= 0
          text: "< BACK"
          onClicked: root.goBack()
        }
        SectionHeader {
          title: root.detail < 0 ? "SYSTEM" : root.names[root.detail]
          tag: root.detail < 0 ? "HARDWARE" : root.tags[root.detail]
        }
        Item { Layout.fillWidth: true }
      }

      Item {
        Layout.fillWidth: true
        Layout.fillHeight: true

        Flickable {
          id: overview
          visible: root.detail < 0
          anchors.fill: parent
          contentWidth: width
          contentHeight: Math.max(height, grid.implicitHeight)
          boundsBehavior: Flickable.StopAtBounds
          interactive: contentHeight > height
          clip: true

          GridLayout {
            id: grid
            width: overview.width
            height: overview.contentHeight
            columns: 2
            columnSpacing: Style.space(7)
            rowSpacing: Style.space(5)

            Repeater {
              id: tiles
              model: 5

              OverviewTile {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.columnSpan: network ? 2 : 1
                Layout.minimumHeight: Style.space(network ? 57 : 103)
                Layout.preferredHeight: Style.space(network ? 64 : 155)
                Layout.maximumHeight: network ? Style.space(71) : Infinity
                Layout.preferredWidth: 1
              }
            }
          }
        }

        Flickable {
          id: details
          visible: root.detail >= 0
          anchors.fill: parent
          contentWidth: width
          contentHeight: detailContent.implicitHeight
          boundsBehavior: Flickable.StopAtBounds
          interactive: contentHeight > height
          clip: true

          Controls.ScrollBar.vertical: Controls.ScrollBar { policy: Controls.ScrollBar.AsNeeded }

          ColumnLayout {
            id: detailContent
            width: Math.max(0, details.width - Style.space(9))
            spacing: Style.space(5)
            readonly property bool network: root.detail === 4
            readonly property bool chip: root.detail === 0 || root.detail === 1

            Rectangle {
              Layout.fillWidth: true
              Layout.preferredHeight: Style.space(detailContent.network ? 216
                : detailContent.chip ? 161 : root.detail === 3 ? 154 : 145)
              color: root.colors.section

              HardwareDiagram {
                anchors.left: parent.left
                anchors.right: readings.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.margins: Style.space(7)
                visible: !detailContent.network
                kind: Math.min(3, Math.max(0, root.detail))
                colors: root.colors
                fraction: root.usage[root.detail]
                cacheFraction: root.host.memoryCacheFraction
                threads: telemetry.threadLoads
                leftAligned: !detailContent.chip
                coreLabels: root.detail === 0
                verticalScale: root.detail === 2 ? 1.12 : root.detail === 3 ? 1.04 : 1
                warning: root.detail === 3 && root.diskWarning
              }

              HistoryTrace {
                anchors.left: parent.left
                anchors.right: readings.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.margins: Style.space(9)
                visible: detailContent.network
                colors: root.colors
                paired: telemetry.netHistory
                mirror: true
                showScale: true
              }

              ColumnLayout {
                id: readings
                anchors.right: parent.right
                anchors.rightMargin: Style.space(10)
                anchors.verticalCenter: parent.verticalCenter
                width: detailContent.chip ? parent.width * 0.53
                  : Math.min(parent.width * 0.35, Style.space(detailContent.network ? 152 : 134))
                spacing: Style.space(detailContent.chip ? 5 : 4)

                Optics.HudDisplay {
                  Layout.fillWidth: true
                  horizontalAlignment: Text.AlignRight
                  text: root.detail >= 0 ? root.headline(root.detail) : ""
                  displayFont: root.displayFont
                  colors: root.colors
                  color: root.detail === 3 && root.diskWarning ? root.colors.critical : root.colors.accent
                  font.pixelSize: Style.space(detailContent.network ? 22 : 39)
                  elide: Text.ElideRight
                }

                Repeater {
                  model: root.detail >= 0 ? root.heroLines(root.detail) : []
                  DataText {
                    required property var modelData
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                    text: modelData[0]
                    color: modelData[1]
                    font.pixelSize: Style.space(detailContent.chip ? 11 : 10)
                    elide: Text.ElideRight
                  }
                }
              }
            }

            Repeater {
              model: root.detail >= 0 ? root.values(root.detail) : []
              Item {
                required property var modelData
                id: stat
                Layout.fillWidth: true
                Layout.preferredHeight: detailContent.network ? Style.space(32) : statRow.implicitHeight

                RowLayout {
                  id: statRow
                  anchors.fill: parent

                  Rectangle {
                    visible: stat.modelData[2] !== undefined
                    Layout.preferredWidth: Style.space(7)
                    Layout.preferredHeight: Style.space(7)
                    color: stat.modelData[2] ?? "transparent"
                  }
                  DataText { text: stat.modelData[0]; color: root.colors.quiet }
                  DataText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideRight
                    text: stat.modelData[1]
                    color: root.colors.ink
                  }
                }

                Rectangle {
                  visible: detailContent.network
                  height: 1
                  anchors.left: parent.left
                  anchors.right: parent.right
                  anchors.bottom: parent.bottom
                  color: root.colors.rule
                }
              }
            }

            Rectangle {
              visible: root.detail >= 0 && !detailContent.network
              color: root.colors.rule
              Layout.fillWidth: true
              Layout.preferredHeight: 1
            }
            DataText {
              visible: root.detail >= 0 && !detailContent.network
              color: root.colors.quiet
              text: root.detail === 2 ? "TOP PROCESSES · RESIDENT MEMORY"
                : root.detail === 3 ? "NVME I/O · UP TO 60 S"
                : root.detail === 0 ? "LOAD HISTORY · UP TO 60 S" : "RADEON LOAD HISTORY · UP TO 60 S"
            }
            HistoryTrace {
              visible: root.detail === 0 || root.detail === 1
              colors: root.colors
              single: root.detail === 0 ? telemetry.cpuHistory : telemetry.gpuHistory
              showScale: true
              Layout.fillWidth: true
              Layout.preferredHeight: Style.space(root.detail === 1 ? 173 : 58)
            }
            HistoryTrace {
              visible: root.detail === 3
              colors: root.colors
              paired: telemetry.diskHistory
              showScale: true
              Layout.fillWidth: true
              Layout.preferredHeight: Style.space(113)
            }
            DataText {
              visible: root.detail === 0
              color: root.colors.quiet
              text: "TOP PROCESSES · CPU / LOGICAL CORE"
            }
            Repeater {
              model: root.detail === 0 || root.detail === 2 ? telemetry.processes : []
              RowLayout {
                required property var modelData
                Layout.fillWidth: true
                DataText {
                  text: modelData.name
                  color: root.colors.ink
                  elide: Text.ElideRight
                  Layout.fillWidth: true
                }
                DataText {
                  text: root.detail === 0 ? modelData.cpu.toFixed(1) + "%"
                    : Metrics.bytes(modelData.rss)
                }
              }
            }
          }
        }
      }

      Item {
        Layout.fillWidth: true
        Layout.preferredHeight: Style.space(9)

        Rectangle { y: -Style.space(5); width: parent.width; height: 1; color: root.colors.rule }
        DataText {
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          color: root.colors.quiet
          font.pixelSize: Style.space(9)
          font.letterSpacing: 0.6
          text: root.detail < 0 ? "CLICK TILE TO INSPECT" : "ESC TO RETURN"
        }
        ActionButton {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          height: Style.space(17)
          text: "BTOP"
          textSize: Style.space(9)
          onClicked: {
            root.close()
            Quickshell.execDetached(["ghostty", "-e", "btop"])
          }
        }
      }
    }
  }
}
