import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Commons

ColumnLayout {
  id: root
  required property var colors
  required property string textFont
  required property string displayFont
  required property bool active

  property string place: ""
  property string locationQuery: ""
  property bool locationReady: false
  property string requestQuery: ""
  property var weather: null
  property double fetchedAt: 0
  property bool failed: false

  spacing: Style.space(8)
  onActiveChanged: if (active) refresh(false)

  function readLocation(raw) {
    let config = {}
    try { config = JSON.parse(raw) || {} } catch (_) {}
    const name = typeof config.name === "string" ? config.name.trim() : ""
    const lat = config.latitude
    const lon = config.longitude
    const coordinates = Number.isFinite(lat) && Math.abs(lat) <= 90
      && Number.isFinite(lon) && Math.abs(lon) <= 180
    const query = coordinates ? lat + "," + lon : encodeURIComponent(name)
    if (query !== locationQuery) {
      locationQuery = query
      weather = null
      fetchedAt = 0
    }
    place = name
    locationReady = true
    if (active) refresh(false)
  }

  function refresh(force) {
    if (!active || !locationReady || fetchWeather.running) return
    if (!force && weather && Date.now() - fetchedAt < 15 * 60 * 1000) return
    requestQuery = locationQuery
    failed = false
    fetchWeather.command = ["curl", "-fsS", "--max-time", "8", "--",
      "https://wttr.in/" + requestQuery + "?format=j1"]
    fetchWeather.running = true
  }

  FileView {
    path: Quickshell.env("HOME") + "/.local/state/omarchy/settings/weather.json"
    preload: true
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.readLocation(text())
    onLoadFailed: root.readLocation("")
  }

  Process {
    id: fetchWeather
    stdout: StdioCollector { id: reply; waitForEnd: true }
    onExited: function(code) {
      if (root.requestQuery !== root.locationQuery) {
        Qt.callLater(() => root.refresh(false))
        return
      }
      try {
        if (code !== 0) throw new Error("Weather request failed")
        const data = JSON.parse(reply.text)
        const conditions = data.current_condition?.[0]
        if (!conditions || !conditions.temp_C || !conditions.weatherDesc?.[0]?.value)
          throw new Error("Invalid weather response")
        root.weather = {
          temperature: conditions.temp_C,
          description: conditions.weatherDesc[0].value.trim(),
          date: data.weather?.[0]?.date || "",
          forecast: (data.weather || []).slice(0, 3),
          city: data.nearest_area?.[0]?.areaName?.[0]?.value || ""
        }
        root.fetchedAt = Date.now()
      } catch (_) {
        root.failed = true
      }
    }
  }

  component WeatherText: Text {
    color: root.colors.ink
    font.family: root.textFont
    font.pixelSize: Style.font.body
    textFormat: Text.PlainText
  }

  RowLayout {
    Layout.fillWidth: true
    spacing: Style.space(6)

    HudHeader {
      title: "WEATHER"
      stamp: "気象"
      colors: root.colors
      displayFont: root.displayFont
    }

    WeatherText {
      Layout.fillWidth: true
      text: root.place || root.weather?.city || ""
      color: root.colors.muted
      font.pixelSize: Style.font.bodySmall
      elide: Text.ElideRight
      horizontalAlignment: Text.AlignRight
    }

    HudButton {
      text: "↻"
      Accessible.name: "Refresh weather"
      paletteColors: root.colors
      textFont: root.textFont
      enabled: !fetchWeather.running
      implicitWidth: Style.space(23)
      implicitHeight: Style.space(23)
      onClicked: root.refresh(true)
    }
  }

  RowLayout {
    visible: root.weather !== null
    Layout.fillWidth: true
    spacing: Style.space(11)

    HudDisplay {
      text: root.weather ? root.weather.temperature + "°C" : ""
      colors: root.colors
      displayFont: root.displayFont
      chromatic: true
      font.pixelSize: Style.space(28)
    }

    WeatherText {
      Layout.fillWidth: true
      text: root.weather?.description || ""
      color: root.colors.muted
      wrapMode: Text.WordWrap
      maximumLineCount: 2
      elide: Text.ElideRight
    }
  }

  WeatherText {
    visible: root.weather === null || root.failed
    text: root.failed ? (root.weather ? "Showing last update" : "Weather unavailable") : "Loading weather…"
    font.pixelSize: Style.font.bodySmall
    color: root.colors.muted
  }

  RowLayout {
    visible: (root.weather?.forecast.length || 0) > 0
    Layout.fillWidth: true
    uniformCellSizes: true
    spacing: 0

    Repeater {
      model: root.weather?.forecast || []

      delegate: Item {
        id: forecastDay
        required property int index
        required property var modelData

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: forecastStats.implicitHeight

        Rectangle {
          visible: forecastDay.index > 0
          width: 1
          anchors.top: parent.top
          anchors.bottom: parent.bottom
          color: root.colors.rule
        }

        ColumnLayout {
          id: forecastStats
          anchors.fill: parent
          anchors.leftMargin: forecastDay.index > 0 ? Style.space(9) : 0
          anchors.rightMargin: Style.space(3)
          spacing: Style.space(2)

          WeatherText {
            text: forecastDay.modelData.date === root.weather?.date ? "TODAY"
              : Qt.formatDateTime(new Date(forecastDay.modelData.date + "T12:00:00"), "ddd").toUpperCase()
            color: root.colors.muted
            font.pixelSize: Style.font.caption
          }

          WeatherText {
            text: forecastDay.modelData.maxtempC + "° / " + forecastDay.modelData.mintempC + "°"
            font.pixelSize: Style.font.bodySmall
          }
        }
      }
    }
  }
}
