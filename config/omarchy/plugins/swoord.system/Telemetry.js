.pragma library

function memory(text) {
  const fields = {}
  for (const line of text.split("\n")) {
    const match = line.match(/^(\w+):\s+(\d+)/)
    if (match) fields[match[1]] = Number(match[2]) * 1024
  }
  if (!fields.MemTotal || fields.MemAvailable === undefined || fields.MemFree === undefined) return null
  const available = Math.min(fields.MemTotal, fields.MemAvailable)
  const free = Math.min(fields.MemTotal, fields.MemFree)
  const cached = Math.min(fields.MemTotal - free, Math.max(0, (fields.Cached ?? 0) - (fields.Shmem ?? 0)))
  return {
    total: fields.MemTotal, available, free, cached, used: fields.MemTotal - free - cached,
    swapTotal: fields.SwapTotal,
    swapUsed: fields.SwapTotal - fields.SwapFree
  }
}

function cpu(text) {
  const samples = {}
  for (const line of text.split("\n")) {
    if (!/^cpu\d*\s/.test(line)) break
    const [id, ...fields] = line.trim().split(/\s+/)
    const ticks = fields.slice(0, 8).map(Number)
    if (ticks.length === 8 && ticks.every(Number.isFinite)) {
      const total = ticks.reduce((sum, tick) => sum + tick, 0)
      samples[id] = { total, idle: ticks[3] + ticks[4] }
    }
  }
  return samples
}

function cpuLoad(previous, current) {
  if (!previous || !current || current.total <= previous.total) return null
  return Math.max(0, Math.min(1, 1 - (current.idle - previous.idle) / (current.total - previous.total)))
}

function defaultRoute(ipv4, ipv6) {
  const candidates = []
  for (const line of ipv4.trim().split("\n").slice(1)) {
    const [name, destination, , flags, , , metric, mask] = line.trim().split(/\s+/)
    if (destination === "00000000" && mask === "00000000" && (parseInt(flags, 16) & 1))
      candidates.push({ name, metric: Number(metric) })
  }
  if (!candidates.length) {
    for (const line of ipv6.trim().split("\n")) {
      const parts = line.trim().split(/\s+/)
      const flags = parseInt(parts[8], 16)
      if (parts.length === 10 && /^0{32}$/.test(parts[0]) && parts[1] === "00"
          && (flags & 1) && !(flags & 0x200) && parts[9] !== "lo")
        candidates.push({ name: parts[9], metric: parseInt(parts[5], 16) })
    }
  }
  candidates.sort((a, b) => a.metric - b.metric)
  return candidates[0]?.name ?? ""
}

function networkCounters(text, iface) {
  if (!iface) return null
  for (const line of text.split("\n")) {
    const separator = line.indexOf(":")
    if (separator < 0 || line.slice(0, separator).trim() !== iface) continue
    const fields = line.slice(separator + 1).trim().split(/\s+/).map(Number)
    if (fields.length >= 16) return [fields[0], fields[8]]
  }
  return null
}

function diskCounters(text, drive) {
  for (const line of text.trim().split("\n")) {
    const fields = line.trim().split(/\s+/)
    // Linux diskstats counts sectors in 512-byte units regardless of hardware sector size.
    if (fields[2] === drive && fields.length >= 14)
      return [Number(fields[5]) * 512, Number(fields[9]) * 512]
  }
  return null
}

function rates(previous, current, elapsed) {
  if (!previous || !current || elapsed < 0.12 || elapsed > 4) return null
  if (current.some((value, index) => !Number.isFinite(value) || value < previous[index])) return null
  return current.map((value, index) => (value - previous[index]) / elapsed)
}

function trafficPeaks(history) {
  return history.reduce((peak, pair) =>
    pair ? [Math.max(peak[0], pair[0]), Math.max(peak[1], pair[1])] : peak, [0, 0])
}

function localAddress(text) {
  try {
    const addresses = JSON.parse(text)[0]?.addr_info ?? []
    return (addresses.find(addr => addr.family === "inet" && addr.scope === "global")
      || addresses.find(addr => addr.scope === "global")
      || addresses.find(addr => addr.scope === "link"))?.local ?? ""
  } catch (_) {
    return ""
  }
}

function wirelessSignal(text, iface) {
  for (const line of text.split("\n")) {
    const separator = line.indexOf(":")
    if (separator < 0 || line.slice(0, separator).trim() !== iface) continue
    const [, link, signal] = line.slice(separator + 1).trim().split(/\s+/).map(Number)
    if (Number.isFinite(link) && Number.isFinite(signal))
      return { link, signal: signal < 0 && signal > -256 ? signal : null }
  }
  return null
}

function filesystem(text) {
  const fields = (text.trim().split("\n").pop() || "").trim().split(/\s+/)
  if (fields.length !== 6 || fields[5] !== "/") return null
  const [total, used, available] = fields.slice(1, 4).map(value => Number(value) * 1024)
  if (!total || ![used, available].every(Number.isFinite)) return null
  const occupancy = used + available
  return { total, used, available, fraction: occupancy > 0 ? used / occupancy : 0 }
}

function processStat(pid, text) {
  // comm is parenthesized and may itself contain spaces, newlines, and parentheses.
  const open = text.indexOf("(")
  const close = text.lastIndexOf(")")
  if (open < 0 || close <= open || Number(text.slice(0, open)) !== pid) return null
  const name = text.slice(open + 1, close)
  if (name === "ps") return null
  const fields = text.slice(close + 1).trim().split(/\s+/)
  const ticks = Number(fields[11]) + Number(fields[12])
  const start = Number(fields[19])
  return Number.isFinite(ticks) && Number.isFinite(start) ? { name, ticks, start } : null
}

function intervalProcesses(previous, current) {
  if (!previous || previous.cpus !== current.cpus) return []
  const ticks = current.total - previous.total
  if (!(ticks > 0)) return []
  // Normalize to one logical CPU. A multithreaded process can exceed 100%.
  const percentPerTick = 100 * current.cpus / ticks
  const rows = []
  for (const pid of Object.keys(current.processes)) {
    const process = current.processes[pid]
    const prior = previous.processes[pid]
    if (!prior || prior.start !== process.start || process.ticks <= prior.ticks) continue
    rows.push({ name: process.name, cpu: (process.ticks - prior.ticks) * percentPerTick })
  }
  return rows.sort((a, b) => b.cpu - a.cpu).slice(0, 5)
}

function memoryProcesses(text) {
  const rows = []
  for (const line of text.trim().split("\n")) {
    const match = line.match(/^\s*(\d+)\s+(.+)$/)
    if (match) rows.push({ name: match[2], rss: Number(match[1]) * 1024 })
    if (rows.length === 5) break
  }
  return rows
}

function append(history, value) {
  return history.slice(-59).concat([value])
}

function bytes(value) {
  if (!Number.isFinite(value)) return "—"
  const units = ["B", "KiB", "MiB", "GiB", "TiB"]
  let index = 0
  while (value >= 1024 && index < units.length - 1) {
    value /= 1024
    index++
  }
  return value.toFixed(index === 0 ? 0 : 1) + " " + units[index]
}

function speed(value) {
  return Number.isFinite(value) ? bytes(value) + "/s" : "—"
}
