import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import qs.Ui
import "../swoord.bar" as BarAppearance

BarWidget {
  id: root
  moduleName: "local.tux-workspaces"

  readonly property color foreground: bar ? bar.barForeground : Color.foreground
  readonly property var workspaceIds: {
    const ids = [1, 2, 3, 4, 5]
    for (const workspace of Hyprland.workspaces.values) {
      if (workspace.id >= 6 && workspace.id <= 10) ids.push(workspace.id)
    }
    return ids.sort((a, b) => a - b)
  }

  function appIconsFor(workspaceId) {
    const workspace = Hyprland.workspaces.values.find(workspace => workspace.id === workspaceId)
    if (!workspace) return []

    const haveDesktopEntries = DesktopEntries.applications.values.length > 0
    const seen = new Set()
    const icons = []
    for (const window of workspace.toplevels.values) {
      const ipc = window.lastIpcObject || {}
      const appId = window.wayland?.appId || ipc.class || ipc.initialClass || ""
      const entry = appId && haveDesktopEntries ? DesktopEntries.heuristicLookup(appId) : null
      const icon = entry?.icon || appId || "application-x-executable"
      const key = (entry?.id || icon).toLowerCase()
      if (seen.has(key)) continue
      seen.add(key)
      icons.push(icon.startsWith("/") ? Util.fileUrl(icon)
                                    : Quickshell.iconPath(icon, "application-x-executable"))
      if (icons.length === 8) break
    }
    return icons
  }

  implicitWidth: strip.implicitWidth
  implicitHeight: strip.implicitHeight

  GridLayout {
    id: strip
    anchors.fill: parent
    columns: root.vertical ? 1 : 2
    columnSpacing: Style.space(6)
    rowSpacing: Style.space(6)

    WidgetButton {
      id: menuButton
      bar: root.bar
      Layout.alignment: Qt.AlignCenter
      hasVisualContent: true
      labelVisible: false
      fixedWidth: root.barSize + logo.width - logo.height
      fixedHeight: root.barSize
      tooltipText: "Omarchy menu"
      onPressed: function(button) {
        if (button === Qt.RightButton)
          Quickshell.execDetached(["xdg-terminal-exec"])
        else
          Quickshell.execDetached(["omarchy-shell", "shell", "toggle", "omarchy.menu", '{"menu":"root"}'])
      }

      Image {
        id: logo
        anchors.centerIn: parent
        readonly property real artworkAspect: 1001 / 153
        readonly property int targetPixels: Math.round(height * Screen.devicePixelRatio)
        height: Style.space(20)
        width: root.vertical ? height : Math.round(height * artworkAspect)
        sourceSize: Qt.size(Math.round(targetPixels * artworkAspect), targetPixels)
        sourceClipRect: root.vertical ? Qt.rect(0, 0, targetPixels, targetPixels) : Qt.rect(0, 0, 0, 0)
        fillMode: Image.PreserveAspectFit
        source: Qt.resolvedUrl("arasaka.svg")
        visible: false
        layer.enabled: true
      }

      ColorOverlay {
        anchors.fill: logo
        source: logo
        color: root.foreground
      }
    }

    Item {
      id: workspaceGroup
      Layout.alignment: Qt.AlignCenter
      implicitWidth: workspaceButtons.implicitWidth + (root.vertical ? 0 : Style.space(8))
      implicitHeight: workspaceButtons.implicitHeight + (root.vertical ? Style.space(8) : 0)

      HoverHandler { id: workspaceHover }

      BarAppearance.GlassBacking {
        anchors.fill: parent
        anchors.margins: Style.space(2)
        foreground: root.foreground
        emphasized: workspaceHover.hovered
      }

      GridLayout {
        id: workspaceButtons
        anchors.centerIn: parent
        columns: root.vertical ? 1 : root.workspaceIds.length
        columnSpacing: Style.space(1)
        rowSpacing: Style.space(1)

        Repeater {
          model: root.workspaceIds

          WidgetButton {
            id: workspaceButton
            required property int modelData
            readonly property var apps: root.appIconsFor(modelData)
            readonly property bool focused: Hyprland.focusedWorkspace?.id === modelData

            bar: root.bar
            Layout.alignment: Qt.AlignCenter
            hasVisualContent: true
            labelVisible: apps.length === 0
            text: modelData === 10 ? "0" : String(modelData)
            foreground: Qt.alpha(root.foreground, 0.6)
            fixedWidth: root.vertical ? root.barSize : Math.max(Style.space(24), icons.implicitWidth + Style.space(6))
            fixedHeight: root.vertical ? Math.max(root.barSize, icons.implicitHeight + Style.space(6)) : root.barSize
            tooltipText: "Workspace " + modelData
            onPressed: function(button) {
              if (button === Qt.LeftButton) {
                Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.focus({ workspace = "' + modelData + '" })'])
              }
            }

            Rectangle {
              anchors.fill: parent
              anchors.margins: Style.space(2)
              z: -1
              radius: Style.space(5)
              color: root.foreground
              opacity: workspaceButton.focused ? 0.18 : (workspaceButton.tooltipHovered ? 0.08 : 0)
            }

            Grid {
              id: icons
              anchors.centerIn: parent
              columns: root.vertical ? 1 : Math.max(1, workspaceButton.apps.length)
              spacing: Style.space(2)

              Repeater {
                model: workspaceButton.apps

                Image {
                  required property string modelData
                  width: Style.space(18)
                  height: width
                  readonly property int targetPixels: Math.round(width * Screen.devicePixelRatio)
                  sourceSize: Qt.size(targetPixels, targetPixels)
                  source: modelData
                  fillMode: Image.PreserveAspectFit
                }
              }
            }
          }
        }
      }
    }
  }
}
