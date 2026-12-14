import QtQuick
import Qt.labs.folderlistmodel
import Quickshell.Io
import "Telemetry.js" as Metrics

Item {
  id: root

  required property bool sampling
  required property int detail
  readonly property string radeon: "/sys/bus/pci/devices/0000:05:00.0"
  readonly property string rtx: "/sys/bus/pci/devices/0000:01:00.0"
  readonly property string drive: "nvme0n1"
  readonly property string driveController: drive.replace(/n\d+$/, "")
  property var previousCpu: ({})
  property var cpuLoad: null
  property var threadLoads: []
  property var cpuTemp: null
  property var cpuHistory: []
  property var gpuLoad: null
  property var gpuTemp: null
  property var gpuUsed: null
  property var gpuTotal: null
  property var gpuHistory: []
  property string rtxState: ""
  property var disk: null
  property var diskRate: null
  property var previousDisk: null
  property var diskHistory: []
  property var diskTemp: null
  property string iface: ""
  property var netRate: null
  property var netHistory: []
  property var previousNet: null
  property var netSession: [0, 0]
  readonly property var netPeak: Metrics.trafficPeaks(netHistory)
  property string netAddress: ""
  property var netSignal: null
  property int addressEpoch: 0
  property double previousTime: 0
  property var processes: []
  property var previousProcessSample: null
  property int processEpoch: 0
  property bool priming: true

  component Reader: FileView {
    preload: false
    blockAllReads: true
    printErrors: false

    function sample() {
      if (path === "") return ""
      reload()
      return text().trim()
    }

    function number() {
      const value = sample()
      return value !== "" && Number.isFinite(Number(value)) ? Number(value) : null
    }
  }

  // Resolve hwmon directories by PCI device, since hwmon numbers can shift across boots.
  FolderListModel {
    id: cpuSensors
    folder: "file:///sys/bus/pci/devices/0000:00:18.3/hwmon"
    showFiles: false
    nameFilters: ["hwmon*"]
  }
  FolderListModel {
    id: gpuSensors
    folder: "file://" + root.radeon + "/hwmon"
    showFiles: false
    nameFilters: ["hwmon*"]
  }
  FolderListModel {
    id: diskSensors
    folder: "file:///sys/class/nvme/" + root.driveController
    showFiles: false
    nameFilters: ["hwmon*"]
  }

  Reader { id: cpuStat; path: "/proc/stat" }
  Reader { id: processStat }
  Reader {
    id: cpuTemperature
    path: cpuSensors.count ? cpuSensors.get(0, "filePath") + "/temp1_input" : ""
  }
  Reader { id: rtxRuntime; path: root.rtx + "/power/runtime_status" }
  Reader { id: rtxPower; path: root.rtx + "/power_state" }
  Reader { id: radeonRuntime; path: root.radeon + "/power/runtime_status" }
  Reader { id: radeonLoad; path: root.radeon + "/gpu_busy_percent" }
  Reader { id: radeonUsed; path: root.radeon + "/mem_info_vram_used" }
  Reader { id: radeonTotal; path: root.radeon + "/mem_info_vram_total" }
  Reader {
    id: radeonTemperature
    path: gpuSensors.count ? gpuSensors.get(0, "filePath") + "/temp1_input" : ""
  }
  Reader { id: route4; path: "/proc/net/route" }
  Reader { id: route6; path: "/proc/net/ipv6_route" }
  Reader { id: netDev; path: "/proc/net/dev" }
  Reader { id: wireless; path: "/proc/net/wireless" }
  Reader { id: diskStats; path: "/proc/diskstats" }
  Reader {
    id: diskTemperature
    path: {
      for (let i = 0; i < diskSensors.count; i++) {
        if (diskSensors.get(i, "fileName").startsWith("hwmon"))
          return diskSensors.get(i, "filePath") + "/temp1_input"
      }
      return ""
    }
  }

  function sampleAddress() {
    if (!sampling || detail !== 4 || !iface || addressQuery.running) return
    addressQuery.epoch = addressEpoch
    addressQuery.command = ["ip", "-j", "address", "show", "dev", iface]
    addressQuery.running = true
  }

  function sampleDiskTemperature() {
    const reading = diskTemperature.number()
    diskTemp = reading === null ? null : reading / 1000
  }

  function sampleGpuMemory(active) {
    gpuUsed = active ? radeonUsed.number() : null
    gpuTotal = active ? radeonTotal.number() : null
  }

  function readCpuProcesses(pids) {
    const ticks = Metrics.cpu(cpuStat.sample())
    if (!ticks.cpu) return
    const snapshot = {}
    for (const pid of pids.split("\n")) {
      if (!/^\d+$/.test(pid)) continue
      const path = "/proc/" + pid + "/stat"
      if (processStat.path === path) processStat.reload()
      else processStat.path = path
      const data = Metrics.processStat(Number(pid), processStat.text())
      if (data) snapshot[pid] = data
    }
    const current = { total: ticks.cpu.total, cpus: Object.keys(ticks).length - 1, processes: snapshot }
    processes = Metrics.intervalProcesses(previousProcessSample, current)
    previousProcessSample = current
  }

  function sampleProcesses() {
    if (!sampling) return
    if (detail === 0 && !pidQuery.running) {
      pidQuery.epoch = processEpoch
      pidQuery.running = true
    } else if (detail === 2 && !memoryQuery.running) {
      memoryQuery.epoch = processEpoch
      memoryQuery.running = true
    }
  }

  function sample() {
    if (!sampling) return

    const now = Date.now()
    const elapsed = (now - previousTime) / 1000
    previousTime = now

    const ticks = Metrics.cpu(cpuStat.sample())
    const fresh = elapsed >= 0.12 && elapsed <= 4
    cpuLoad = fresh ? Metrics.cpuLoad(previousCpu.cpu, ticks.cpu) : null
    // This Ryzen's logical CPUs are numbered in sibling pairs: 0/1, 2/3, ... 14/15.
    threadLoads = Array.from({ length: 16 }, (_, thread) => {
      const key = "cpu" + thread
      return fresh ? Metrics.cpuLoad(previousCpu[key], ticks[key]) : null
    })
    previousCpu = ticks
    if (fresh) cpuHistory = Metrics.append(cpuHistory, cpuLoad)
    const tctl = cpuTemperature.number()
    cpuTemp = tctl === null ? null : tctl / 1000

    // Read kernel-cached PCI power state only. Opening the NVIDIA driver for
    // utilization or temperature can resume the device even after an active check.
    const runtime = rtxRuntime.sample()
    if (runtime === "suspended") {
      const pciState = rtxPower.sample()
      rtxState = pciState ? "SLEEP // " + pciState.toUpperCase() : "SLEEP"
    } else {
      rtxState = runtime === "active" ? "ACTIVE" : (runtime.toUpperCase() || "UNAVAILABLE")
    }

    const radeonActive = radeonRuntime.sample() === "active"
    const busy = radeonActive ? radeonLoad.number() : null
    const edge = radeonActive ? radeonTemperature.number() : null
    gpuLoad = busy === null ? null : busy / 100
    gpuTemp = edge === null ? null : edge / 1000
    if (fresh) gpuHistory = Metrics.append(gpuHistory, gpuLoad)
    if (detail === 1) sampleGpuMemory(radeonActive)

    const route = Metrics.defaultRoute(route4.sample(), "")
      || Metrics.defaultRoute("", route6.sample())
    const counters = Metrics.networkCounters(netDev.sample(), route)
    const routeChanged = route !== iface
    const reset = routeChanged || !counters || (previousNet && counters.some((value, i) => value < previousNet[i]))
    netRate = reset ? null : Metrics.rates(previousNet, counters, elapsed)
    if (reset) {
      netHistory = []
      netSession = [0, 0]
    } else if (previousNet) {
      netSession = counters.map((value, i) => netSession[i] + value - previousNet[i])
    }
    iface = route
    previousNet = counters
    if (fresh && route) netHistory = Metrics.append(netHistory, netRate)
    if (detail === 4) netSignal = Metrics.wirelessSignal(wireless.sample(), iface)

    const diskCounters = Metrics.diskCounters(diskStats.sample(), drive)
    diskRate = Metrics.rates(previousDisk, diskCounters, elapsed)
    previousDisk = diskCounters
    if (fresh) diskHistory = Metrics.append(diskHistory, diskRate)
    if (detail === 3) sampleDiskTemperature()
  }

  onSamplingChanged: {
    if (sampling) {
      priming = true
      previousTime = 0
      previousCpu = ({})
      previousNet = null
      previousDisk = null
      cpuHistory = []
      gpuHistory = []
      netHistory = []
      netSession = [0, 0]
      diskHistory = []
      sample()
      diskQuery.running = true
    } else {
      priming = true
      processEpoch++
      diskQuery.running = false
      pidQuery.running = false
      memoryQuery.running = false
      addressEpoch++
      addressQuery.running = false
    }
  }

  onDetailChanged: {
    processEpoch++
    pidQuery.running = false
    memoryQuery.running = false
    processes = []
    previousProcessSample = null
    if (sampling && detail === 1) sampleGpuMemory(radeonRuntime.sample() === "active")
    if (sampling && detail === 3) sampleDiskTemperature()
    if (sampling && detail === 4) {
      netSignal = Metrics.wirelessSignal(wireless.sample(), iface)
      Qt.callLater(sampleAddress)
    }
    Qt.callLater(sampleProcesses)
  }

  onIfaceChanged: {
    addressEpoch++
    addressQuery.running = false
    netAddress = ""
    Qt.callLater(sampleAddress)
  }

  Timer {
    running: root.sampling && root.priming
    interval: 180
    onTriggered: {
      root.sample()
      root.priming = false
    }
  }
  Timer { running: root.sampling && !root.priming; interval: 1000; repeat: true; onTriggered: root.sample() }
  Timer { running: root.sampling; interval: 8000; repeat: true; onTriggered: diskQuery.running = true }
  Timer { running: root.sampling && root.detail === 4; interval: 8000; repeat: true; onTriggered: root.sampleAddress() }
  Timer {
    running: root.sampling && (root.detail === 0 || root.detail === 2)
    interval: root.detail === 0 ? 1000 : 4000
    repeat: true
    onTriggered: root.sampleProcesses()
  }

  Process {
    id: addressQuery
    property int epoch: -1
    stdout: StdioCollector {
      onStreamFinished: {
        if (root.sampling && root.detail === 4 && addressQuery.epoch === root.addressEpoch)
          root.netAddress = Metrics.localAddress(text)
      }
    }
  }

  Process {
    id: diskQuery
    command: ["df", "-Pk", "/"]
    environment: ({ LC_ALL: "C" })
    stdout: StdioCollector {
      onStreamFinished: if (root.sampling) root.disk = Metrics.filesystem(text)
    }
  }

  Process {
    id: pidQuery
    property int epoch: -1
    command: ["ls", "-1", "--color=never", "/proc"]
    stdout: StdioCollector {
      onStreamFinished: {
        if (root.sampling && root.detail === 0 && pidQuery.epoch === root.processEpoch)
          root.readCpuProcesses(text)
      }
    }
  }

  Process {
    id: memoryQuery
    property int epoch: -1
    command: ["ps", "-eo", "rss=,comm=", "--sort=-rss"]
    environment: ({ LC_ALL: "C" })
    stdout: StdioCollector {
      onStreamFinished: if (root.sampling && root.detail === 2 && memoryQuery.epoch === root.processEpoch)
        root.processes = Metrics.memoryProcesses(text)
    }
  }
}
