import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs.Commons
import qs.Ui
import "Model.js" as Model

Panel {
  id: root
  moduleName: "omarchy.clock"
  ipcTarget: "omarchy.clock"
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null
  readonly property var barIdentity: hostWidget || root
  readonly property string textFont: "JetBrainsMono Nerd Font"
  readonly property string displayFont: {
    if (rajdhaniBold.status === FontLoader.Ready && rajdhaniSemibold.status === FontLoader.Ready)
      return rajdhaniBold.name
    const families = Qt.fontFamilies()
    if (families.includes("Rajdhani")) return "Rajdhani"
    return families.includes("Chakra Petch") ? "Chakra Petch" : textFont
  }
  readonly property var colors: ({
    base: Qt.rgba(14 / 255, 18 / 255, 26 / 255, 0.90),
    section: Qt.rgba(50 / 255, 63 / 255, 84 / 255, 0.11),
    raised: "#192636", recessed: "#0b121c", line: "#4b5b70",
    rule: Qt.rgba(1, 42 / 255, 75 / 255, 0.20),
    ink: "#edf3fa", muted: "#a5b4c5", quiet: "#8393a7", selection: "#123543",
    accent: "#00f0ff", critical: "#ff2a4b"
  })

  FontLoader { id: rajdhaniBold; source: Qt.resolvedUrl("fonts/Rajdhani-Bold.ttf") }
  FontLoader { id: rajdhaniSemibold; source: Qt.resolvedUrl("fonts/Rajdhani-SemiBold.ttf") }

  property date today: new Date()
  property date selected: today
  property int viewYear: today.getFullYear()
  property int viewMonth: today.getMonth()
  readonly property int weekStart: Model.normalizedWeekStart(setting("weekStartDay", null), Qt.locale().firstDayOfWeek)
  readonly property var weekdays: Model.weekdayOrder(weekStart)
  readonly property var calendarDays: {
    const days = []
    for (const week of Model.monthGrid(viewYear, viewMonth, weekStart, Model.keyForDate(today)))
      for (const day of week.days) days.push(day)
    return days
  }
  readonly property string selectedDay: Model.keyForDate(selected)
  readonly property string visibleMonth: Qt.formatDateTime(new Date(viewYear, viewMonth, 1, 12), "MMMM yyyy")
  readonly property var battery: UPower.displayDevice
  readonly property bool hasBattery: battery?.isPresent === true
  readonly property real charge: hasBattery ? Math.max(0, Math.min(1, battery.percentage)) : 0
  readonly property bool charging: hasBattery && battery.state === UPowerDeviceState.Charging
  readonly property bool discharging: hasBattery && battery.state === UPowerDeviceState.Discharging
  readonly property bool lowBattery: hasBattery && charge <= 0.2
  readonly property color batteryColor: lowBattery ? colors.critical : colors.accent
  readonly property int batteryPercent: Math.round(charge * 100)
  readonly property int segmentCount: 12
  readonly property int filledSegments: charge >= 1 ? segmentCount
    : (charge > 0 ? Math.max(1, Math.min(segmentCount - 1, Math.round(charge * segmentCount))) : 0)
  readonly property string batteryStatus: {
    if (!hasBattery) return "No battery detected"
    if (battery.state === UPowerDeviceState.FullyCharged) return "Fully charged"
    const seconds = charging ? battery.timeToFull : (discharging ? battery.timeToEmpty : 0)
    if (!(seconds > 0)) return charging ? "Charging" : (UPower.onBattery ? "On battery" : "Plugged in")
    const minutes = Math.max(1, Math.round(seconds / 60))
    const duration = minutes < 60 ? minutes + "m"
      : Math.floor(minutes / 60) + "h " + minutes % 60 + "m"
    return duration + (charging ? " until full" : " remaining")
  }

  function open() {
    refresh()
    controller.show()
    Qt.callLater(() => { if (root.opened) setHoverSuppressed(true) })
  }

  function close() {
    setHoverSuppressed(false)
    controller.hide()
  }

  function toggle() { opened ? close() : open() }

  function setHoverSuppressed(value) {
    if (bar && typeof bar.setCenterHoverRevealSuppressed === "function")
      bar.setCenterHoverRevealSuppressed(value)
  }

  function refresh() {
    today = new Date()
    goToToday()
  }

  function goToToday() {
    selected = today
    viewYear = today.getFullYear()
    viewMonth = today.getMonth()
  }

  function moveMonth(delta) {
    const next = Model.stepMonth(viewYear, viewMonth, delta)
    viewYear = next.year
    viewMonth = next.month
  }

  function toggleWeekStart() {
    const entry = Object.assign({}, settings, { id: moduleName,
      weekStartDay: Model.weekStartSettingName(Model.toggledWeekStart(weekStart)) })
    settings = entry
    if (hostWidget) hostWidget.settings = entry
    if (bar && bar.shell && typeof bar.shell.updateEntryInline === "function")
      bar.shell.updateEntryInline(moduleName, entry)
  }

  SystemClock {
    precision: SystemClock.Minutes
    onDateChanged: {
      const followingToday = root.selectedDay === Model.keyForDate(root.today)
        && root.viewYear === root.today.getFullYear() && root.viewMonth === root.today.getMonth()
      root.today = date
      if (followingToday) root.goToToday()
    }
  }

  component DashboardText: Text {
    color: root.colors.ink
    font.family: root.textFont
    font.pixelSize: Style.font.body
    textFormat: Text.PlainText
  }

  component Section: Rectangle {
    id: section
    default property alias fields: contents.data
    property bool divider: true

    Layout.fillWidth: true
    implicitHeight: contents.implicitHeight + Style.space(18)
    color: root.colors.section

    Rectangle {
      visible: section.divider
      width: parent.width
      height: 1
      color: root.colors.rule
    }

    ColumnLayout {
      id: contents
      anchors.fill: parent
      anchors.margins: Style.space(9)
      spacing: Style.space(7)
    }
  }

  component Header: HudHeader {
    colors: root.colors
    displayFont: root.displayFont
  }

  component MonthButton: HudButton {
    paletteColors: root.colors
    textFont: root.textFont
    glyphSize: Style.font.heading
  }

  OpticKeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.barIdentity
    bar: root.bar
    open: root.opened
    centerOnBar: true
    focusTarget: keys
    padding: 0
    borderSpec: Border.none()
    contentWidth: panel.fittedContentWidth(Style.space(600))
    contentHeight: panel.fittedContentHeight(scroll.contentHeight + footer.height + Style.space(13))

    HudFrame {
      anchors.fill: parent
      colors: root.colors
      opened: root.opened
    }

    PanelKeyCatcher {
      id: keys
      anchors.fill: parent
      blocked: todayList.editor.activeFocus
      onCloseRequested: root.close()
      onActivateRequested: root.goToToday()
      onMoveRequested: function(dx, dy) { root.moveMonth(dx || dy * 12) }
      onTabRequested: function(direction) {
        if (direction > 0) todayList.editor.forceActiveFocus()
        else root.switchPanel(direction)
      }
      onTextKey: function(value) {
        if (value === "t" || value === "T") root.goToToday()
        else if (value === "w" || value === "W") root.toggleWeekStart()
      }

      Flickable {
        id: scroll
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: footer.top
        contentWidth: width
        contentHeight: grid.implicitHeight + Style.space(27)
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height
        clip: true

        Rectangle {
          visible: grid.columns === 2
          x: grid.x + leftColumn.width + Math.floor(grid.columnSpacing / 2)
          y: grid.y
          width: 1
          height: grid.height
          color: root.colors.rule
        }

        GridLayout {
          id: grid
          x: Style.space(16)
          y: Style.space(18)
          width: Math.max(0, scroll.width - 2 * x)
          columns: width >= Style.space(470) ? 2 : 1
          columnSpacing: Style.space(14)
          rowSpacing: Style.space(8)

          ColumnLayout {
            id: leftColumn
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            spacing: Style.space(8)

            Section {
              divider: false

              RowLayout {
                Layout.fillWidth: true
                spacing: Style.space(12)

                HudPortrait {
                  tint: root.colors.critical
                  source: Qt.resolvedUrl("profile.jpg")
                  Layout.leftMargin: Style.space(3)
                  Layout.topMargin: Style.space(3)
                  Layout.bottomMargin: Style.space(3)
                }

                ColumnLayout {
                  Layout.fillWidth: true
                  spacing: Style.space(3)

                  DashboardText {
                    text: "// NETRUNNER.ID"
                    color: root.colors.muted
                    font.pixelSize: Style.font.bodySmall
                    font.letterSpacing: Style.space(1)
                  }

                  HudDisplay {
                    text: "swoord"
                    displayFont: root.displayFont
                    colors: root.colors
                    chromatic: true
                    font.pixelSize: Style.space(28)
                  }
                }
              }
            }

            Section {
              Layout.fillHeight: true

              RowLayout {
                Layout.fillWidth: true

                Header {
                  title: root.visibleMonth.toUpperCase()
                  Layout.fillWidth: true
                }

                MonthButton {
                  text: "‹"
                  Accessible.name: "Previous month"
                  onClicked: root.moveMonth(-1)
                }

                MonthButton {
                  text: "›"
                  Accessible.name: "Next month"
                  onClicked: root.moveMonth(1)
                }
              }

              GridLayout {
                Layout.fillWidth: true
                columns: 7
                columnSpacing: Style.space(3)
                rowSpacing: Style.space(3)

                Repeater {
                  model: root.weekdays
                  delegate: DashboardText {
                    required property int modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: Style.space(20)
                    text: Qt.locale("en_US").dayName(modelData, Locale.ShortFormat).slice(0, 2).toUpperCase()
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: Style.font.bodySmall
                    color: root.colors.muted
                  }
                }

                Repeater {
                  model: root.calendarDays
                  delegate: Rectangle {
                    id: dayCell
                    required property var modelData
                    readonly property bool selected: modelData.key === root.selectedDay
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: Style.space(26)
                    color: selected ? root.colors.selection : (dayMouse.containsMouse ? root.colors.raised : "transparent")
                    Rectangle {
                      visible: dayCell.selected || dayMouse.containsMouse
                      anchors.fill: parent
                      color: "transparent"
                      border.color: dayCell.selected ? root.colors.accent : Qt.alpha(root.colors.accent, 0.55)
                      layer.enabled: dayCell.selected
                      layer.effect: HudGlow { tint: root.colors.accent }
                    }

                    DashboardText {
                      anchors.centerIn: parent
                      text: dayCell.modelData.day
                      color: dayCell.selected ? root.colors.accent
                        : (dayCell.modelData.inMonth ? root.colors.ink : root.colors.quiet)
                      font.bold: dayCell.modelData.today
                    }

                    Rectangle {
                      visible: dayCell.modelData.today
                      width: Style.space(7)
                      height: 1
                      anchors.bottom: parent.bottom
                      anchors.bottomMargin: Style.space(3)
                      anchors.horizontalCenter: parent.horizontalCenter
                      color: root.colors.critical
                    }

                    MouseArea {
                      id: dayMouse
                      anchors.fill: parent
                      hoverEnabled: true
                      cursorShape: Qt.PointingHandCursor
                      onClicked: {
                        const day = dayCell.modelData
                        root.selected = new Date(day.year, day.month, day.day, 12)
                        root.viewYear = day.year
                        root.viewMonth = day.month
                      }
                    }
                  }
                }
              }

              Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: root.colors.rule
              }

              DashboardText {
                Layout.fillWidth: true
                text: Qt.formatDateTime(root.selected, "dddd, d MMMM")
                color: root.colors.muted
                font.pixelSize: Style.font.bodySmall
                elide: Text.ElideRight
              }

              Item { Layout.fillHeight: true }
            }
          }

          ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            spacing: Style.space(8)

            Section {
              divider: false

              RowLayout {
                Layout.fillWidth: true

                Header {
                  title: "BATTERY"
                  stamp: "電力"
                }

                Item { Layout.fillWidth: true }

                HudDisplay {
                  visible: root.hasBattery
                  text: root.batteryPercent + "%"
                  displayFont: root.displayFont
                  colors: root.colors
                  color: root.batteryColor
                  font.pixelSize: Style.space(20)
                  cyanHalo: !root.lowBattery
                }
              }

              RowLayout {
                visible: root.hasBattery
                Layout.fillWidth: true
                spacing: Style.space(4)
                uniformCellSizes: true

                Repeater {
                  model: root.segmentCount

                  Rectangle {
                    id: slot
                    required property int index
                    readonly property bool filled: index < root.filledSegments

                    Layout.fillWidth: true
                    Layout.preferredHeight: Style.space(12)
                    color: root.colors.recessed
                    border.color: "#263547"

                    Rectangle {
                      visible: slot.filled
                      anchors.fill: parent
                      color: root.batteryColor
                      layer.enabled: slot.filled && !root.lowBattery
                      layer.effect: HudGlow { tint: root.colors.accent }
                    }
                  }
                }
              }

              DashboardText {
                Layout.fillWidth: true
                text: root.lowBattery ? "Low battery · " + root.batteryStatus : root.batteryStatus
                color: root.lowBattery ? root.colors.critical : root.colors.muted
                font.pixelSize: Style.font.bodySmall
                wrapMode: Text.WordWrap
              }
            }

            Section {
              WeatherCard {
                Layout.fillWidth: true
                colors: root.colors
                textFont: root.textFont
                displayFont: root.displayFont
                active: root.opened
              }
            }

            Section {
              Layout.fillHeight: true

              TodayCard {
                id: todayList
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                colors: root.colors
                textFont: root.textFont
                displayFont: root.displayFont
                onCloseRequested: root.close()
              }

              Item { Layout.fillHeight: true }
            }
          }
        }
      }

      Rectangle {
        anchors.left: footer.left
        anchors.right: footer.right
        anchors.bottom: footer.top
        anchors.bottomMargin: Style.space(3)
        height: 1
        color: root.colors.rule
      }

      RowLayout {
        id: footer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: Style.space(16)
        anchors.rightMargin: Style.space(16)
        anchors.bottomMargin: Style.space(8)
        height: Style.space(9)

        DashboardText {
          Layout.fillWidth: true
          text: "KIROSHI.OPTICS // SYS.OK"
          color: root.colors.quiet
          font.pixelSize: Style.space(9)
          font.letterSpacing: 0.6
        }

        DashboardText {
          text: "BLR"
          color: Qt.lighter(root.colors.critical, 1.15)
          opacity: 0.70
          font.pixelSize: Style.space(9)
          font.letterSpacing: 0.6
        }
      }
    }
  }
}
