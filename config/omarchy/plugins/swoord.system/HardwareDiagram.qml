import QtQuick
import QtQuick.Shapes

Item {
  id: root

  required property int kind
  required property var colors
  property var fraction: null
  property real cacheFraction: 0
  property var threads: []
  property bool warning: false
  property bool leftAligned: false
  property bool coreLabels: false
  property real verticalScale: 1

  readonly property real diagramWidth: [140, 162, 154, 166][kind]
  readonly property real diagramHeight: [108, 98, 47, 58][kind]
  readonly property color bus: colors.line
  readonly property color signal: warning ? colors.critical : colors.accent

  function polyline(coordinates) {
    return coordinates.map(([x, y]) => Qt.point(x, y))
  }

  function box(x, y, width, height) {
    return polyline([[x, y], [x + width, y], [x + width, y + height], [x, y + height], [x, y]])
  }

  function outlines() {
    switch (kind) {
    case 0:
      return [polyline([[31, 8], [112, 8], [120, 16], [120, 91], [112, 100], [20, 100], [20, 19], [31, 8]]),
        box(26, 14, 88, 80)]
    case 1: {
      const paths = [polyline([[9, 5], [154, 5], [158, 10], [158, 88], [151, 93], [9, 93], [4, 88], [4, 10], [9, 5]]),
        box(40, 12, 82, 74), box(47, 18, 68, 62), box(51, 22, 60, 54)]
      return paths.concat(vramModules())
    }
    case 2:
      return [polyline([[3, 5], [151, 5], [151, 18], [146, 18], [146, 25], [151, 25], [151, 36],
        [83, 36], [79, 32], [75, 32], [71, 36], [3, 36], [3, 25], [8, 25], [8, 18], [3, 18], [3, 5]])]
    default:
      return [box(23, 17, 23, 24), box(57, 9, 24, 40), box(84, 9, 24, 40), box(111, 9, 24, 40)]
    }
  }

  function vramModules() {
    const paths = []
    for (const x of [11, 132]) {
      for (let y = 12; y <= 64; y += 25) paths.push(box(x, y, 19, 20))
    }
    return paths
  }

  function pins() {
    const paths = []
    if (kind === 0) {
      for (let p = 29; p <= 109; p += 5) {
        paths.push(polyline([[p, 2], [p, 7]]), polyline([[p, 101], [p, 106]]))
        const y = p - 16
        paths.push(polyline([[10, y], [19, y]]), polyline([[121, y], [130, y]]))
      }
    } else if (kind === 1) {
      for (let y = 26; y < 78; y += 6.5) {
        paths.push(polyline([[33, y], [39, y]]), polyline([[123, y], [129, y]]))
      }
    } else if (kind === 2) {
      for (let x = 7; x < 150; x += 2.7) {
        if (x < 71 || x > 83) paths.push(polyline([[x, 37], [x, 44]]))
      }
    } else {
      for (let y = 8; y < 51; y += 2.5) {
        if (y <= 19 || y >= 27) paths.push(polyline([[144, y], [161, y]]))
      }
    }
    return paths
  }

  function slots() {
    const cells = []
    if (kind === 0) {
      for (let i = 0; i < 8; i++)
        cells.push([31 + (i % 4) * 20, 24 + Math.floor(i / 4) * (coreLabels ? 35 : 32), 17, 29])
    } else if (kind === 1) {
      for (let i = 0; i < 32; i++) cells.push([54 + (i % 8) * 7, 26 + Math.floor(i / 8) * 12, 5, 10])
    } else if (kind === 2) {
      for (let i = 0; i < 12; i++) cells.push([13 + i * 10.9, 10, 9, 19])
    } else {
      for (let i = 0; i < 18; i++) {
        const bank = Math.floor(i / 6)
        cells.push([60 + bank * 27 + (i % 2) * 9, 13 + (Math.floor(i / 2) % 3) * 11, 8, 10])
      }
    }
    return cells
  }

  function segmentCount(value, total) {
    if (value >= 1) return total
    if (!(value > 0)) return 0
    return Math.max(1, Math.min(total - 1, Math.round(total * value)))
  }

  function cacheSlots(cells) {
    if (kind !== 2) return []
    const start = segmentCount(fraction, cells.length)
    const end = Math.max(start, segmentCount(fraction + cacheFraction, cells.length))
    return cells.slice(start, end).map(cell => box(...cell))
  }

  function threadSlots(cells) {
    const tracks = []
    for (const [x, y, , h] of cells) {
      for (let sibling = 0; sibling < 2; sibling++) tracks.push(box(x + 2 + sibling * 7, y + 2, 5, h - 4))
    }
    return tracks
  }

  function illuminated(cells) {
    if (kind !== 0) return cells.slice(0, segmentCount(fraction, cells.length)).map(cell => box(...cell))
    const paths = []
    for (let i = 0; i < cells.length; i++) {
      const [x, y, , h] = cells[i]
      for (let sibling = 0; sibling < 2; sibling++) {
        const load = threads[i * 2 + sibling]
        if (!(load > 0)) continue
        const on = Math.min(h - 4, Math.max(2, Math.round(load * (h - 4))))
        paths.push(box(x + 2 + sibling * 7, y + h - 2 - on, 5, on))
      }
    }
    return paths
  }

  Shape {
    width: root.diagramWidth
    height: root.diagramHeight
    anchors.verticalCenter: parent.verticalCenter
    x: root.leftAligned ? 0 : (parent.width - width) / 2
    transformOrigin: root.leftAligned ? Item.Left : Item.Center
    scale: Math.max(0, Math.min(root.width / width, root.height / (height * root.verticalScale), 2.6))
    transform: Scale {
      origin.y: root.diagramHeight / 2
      yScale: root.verticalScale
    }
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      strokeWidth: 1
      strokeColor: root.bus
      fillColor: "transparent"
      PathMultiline { paths: root.outlines() }
    }

    ShapePath {
      strokeWidth: 1
      strokeColor: root.bus
      fillColor: "transparent"
      PathSvg { path: root.kind === 3 ? "M 3 54 L 3 38 A 9 9 0 0 0 3 20 L 3 4 H 144 V 21 H 140 V 27 H 144 V 54 Z" : "" }
    }

    ShapePath {
      strokeWidth: 1
      strokeColor: Qt.lighter(root.bus, 1.22)
      fillColor: "transparent"
      PathMultiline { paths: root.pins() }
    }

    ShapePath {
      strokeWidth: 0.75
      strokeColor: Qt.alpha(root.bus, 0.85)
      fillColor: "transparent"
      PathMultiline {
        paths: root.kind === 3 ? [
          root.polyline([[14, 19], [18, 19], [20, 22], [23, 22]]),
          root.polyline([[14, 39], [18, 39], [20, 35], [23, 35]]),
          root.polyline([[46, 23], [50, 23], [54, 16], [57, 16]]),
          root.polyline([[46, 29], [57, 29]]),
          root.polyline([[46, 35], [50, 35], [54, 42], [57, 42]]),
          root.polyline([[27, 31], [32, 26], [37, 26]]),
          root.polyline([[29, 35], [36, 29], [40, 29]])
        ] : root.kind === 1 ? root.vramModules().map(track => {
          const corner = track[0]
          return root.box(corner.x + 3, corner.y + 3, 13, 14)
        }) : []
      }
    }

    ShapePath {
      strokeWidth: -1
      fillColor: Qt.alpha(root.bus, 0.49)
      PathMultiline { paths: root.slots().map(cell => root.box(...cell)) }
    }

    ShapePath {
      strokeWidth: -1
      fillColor: Qt.alpha(root.bus, 0.68)
      PathMultiline {
        paths: root.kind === 0 ? root.threadSlots(root.slots()) : (root.kind === 1 ? root.vramModules() : [])
      }
    }

    ShapePath {
      strokeWidth: -1
      fillColor: Qt.lighter(root.bus, 1.72)
      PathMultiline { paths: root.kind === 0 ? [root.polyline([[29, 18], [36, 18], [29, 25], [29, 18]])] : [] }
    }

    ShapePath {
      strokeWidth: -1
      fillColor: root.colors.cache
      PathMultiline { paths: root.cacheSlots(root.slots()) }
    }

    ShapePath {
      strokeWidth: -1
      fillColor: root.signal
      PathMultiline { paths: root.illuminated(root.slots()) }
    }

    Repeater {
      model: root.kind === 0 && root.coreLabels ? root.slots() : []

      Text {
        required property int index
        required property var modelData
        x: modelData[0]
        y: modelData[1] + modelData[3]
        width: modelData[2]
        horizontalAlignment: Text.AlignHCenter
        text: "C" + index
        color: root.colors.quiet
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 6
      }
    }
  }
}
