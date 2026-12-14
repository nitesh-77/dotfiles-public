import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Commons

ColumnLayout {
  id: root

  required property var colors
  required property string textFont
  required property string displayFont
  readonly property int inputHeight: Style.space(30)
  property alias editor: taskField
  signal closeRequested()

  property var tasks: []
  property var pendingTasks: null
  property string pendingDraft: ""
  property bool loaded: false
  property string errorText: ""

  spacing: Style.space(8)

  function submit() {
    const label = taskField.text.trim()
    if (!label) return
    const id = Date.now().toString(36) + "-" + Math.random().toString(36).slice(2, 10)
    save([...tasks, { id: id, text: label, done: false }], taskField.text)
  }

  function save(next, draft) {
    if (!loaded || pendingTasks !== null) return
    pendingTasks = next
    pendingDraft = draft || ""
    taskFile.setText(JSON.stringify(next, null, 2) + "\n")
  }

  FileView {
    id: taskFile
    path: Quickshell.env("HOME") + "/.local/state/omarchy/settings/clock-tasks.json"
    preload: true
    watchChanges: true
    atomicWrites: true
    blockWrites: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      try {
        const data = JSON.parse(text())
        if (!Array.isArray(data) || data.some(task =>
            !task || typeof task.id !== "string" || typeof task.text !== "string" || typeof task.done !== "boolean"))
          throw new Error("Invalid task file")
        root.tasks = data
        root.loaded = true
        root.errorText = ""
      } catch (_) {
        root.loaded = false
        root.errorText = "Could not read the task list"
      }
    }
    onLoadFailed: {
      root.loaded = false
      root.errorText = "Could not read the task list"
    }
    onSaved: {
      if (root.pendingTasks !== null) root.tasks = root.pendingTasks
      if (root.pendingDraft && taskField.text === root.pendingDraft) taskField.clear()
      root.pendingTasks = null
      root.pendingDraft = ""
      root.errorText = ""
    }
    onSaveFailed: {
      root.pendingTasks = null
      root.pendingDraft = ""
      root.errorText = "Could not save tasks"
    }
  }

  component TaskAction: HudButton {
    paletteColors: root.colors
    textFont: root.textFont
  }

  RowLayout {
    Layout.fillWidth: true

    HudHeader {
      title: "TODAY"
      stamp: "任務"
      colors: root.colors
      displayFont: root.displayFont
    }

    Item { Layout.fillWidth: true }

    Text {
      visible: root.loaded
      text: root.tasks.filter(task => !task.done).length + " open"
      color: root.colors.muted
      font.family: root.textFont
      font.pixelSize: Style.font.bodySmall
    }
  }

  RowLayout {
    Layout.fillWidth: true
    spacing: Style.space(4)

    Controls.TextField {
      id: taskField
      Layout.fillWidth: true
      Layout.preferredHeight: root.inputHeight
      hoverEnabled: true
      placeholderText: "Add a task"
      placeholderTextColor: root.colors.muted
      color: root.colors.ink
      font.family: root.textFont
      font.pixelSize: Style.font.body
      selectionColor: root.colors.accent
      selectedTextColor: root.colors.base
      maximumLength: 160
      enabled: root.loaded
      selectByMouse: true
      background: Rectangle {
        color: root.colors.recessed
        border.color: taskField.activeFocus || taskField.hovered ? root.colors.accent : root.colors.line
      }
      onAccepted: root.submit()
      Keys.onEscapePressed: root.closeRequested()
    }

    Item {
      Layout.preferredWidth: root.inputHeight
      Layout.preferredHeight: root.inputHeight

      HoverHandler { id: addHover }

      TaskAction {
        anchors.fill: parent
        text: "+"
        framed: true
        hoverCue: addHover.hovered
        Accessible.name: "Add task"
        enabled: root.loaded && taskField.text.trim().length > 0
        onClicked: root.submit()
      }
    }
  }

  Text {
    visible: root.errorText !== "" || (root.loaded && root.tasks.length === 0)
    text: root.errorText || "No tasks yet"
    color: root.errorText ? root.colors.critical : root.colors.muted
    font.family: root.textFont
    font.pixelSize: Style.font.bodySmall
  }

  ListView {
    id: list
    visible: root.tasks.length > 0
    Layout.fillWidth: true
    Layout.preferredHeight: Math.min(count, 3) * Style.space(28)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: root.tasks

    Controls.ScrollBar.vertical: Controls.ScrollBar {
      policy: list.count > 3 ? Controls.ScrollBar.AsNeeded : Controls.ScrollBar.AlwaysOff
    }

    delegate: RowLayout {
      id: taskRow
      required property var modelData
      width: list.width - (list.count > 3 ? Style.space(10) : 0)
      height: Style.space(28)
      spacing: Style.space(6)

      TaskAction {
        text: taskRow.modelData.done ? "✓" : ""
        framed: true
        highlighted: taskRow.modelData.done
        implicitWidth: Style.space(21)
        implicitHeight: Style.space(21)
        Accessible.name: taskRow.modelData.done ? "Mark incomplete" : "Complete task"
        onClicked: root.save(root.tasks.map(task =>
          task.id === taskRow.modelData.id ? { id: task.id, text: task.text, done: !task.done } : task))
      }

      Text {
        Layout.fillWidth: true
        text: taskRow.modelData.text
        textFormat: Text.PlainText
        color: taskRow.modelData.done ? root.colors.muted : root.colors.ink
        font.family: root.textFont
        font.pixelSize: Style.font.body
        font.strikeout: taskRow.modelData.done
        elide: Text.ElideRight
      }

      TaskAction {
        text: "×"
        Accessible.name: "Remove task"
        onClicked: root.save(root.tasks.filter(task => task.id !== taskRow.modelData.id))
      }
    }
  }
}
