local app_bindings = {
  { "SUPER + RETURN", "Terminal", 'uwsm-app -- xdg-terminal-exec --dir="$(omarchy-cmd-terminal-cwd)"' },
  { "SUPER + SHIFT + RETURN", "Browser", "omarchy-launch-browser" },
  { "SUPER + SHIFT + F", "File manager", "uwsm-app -- nautilus --new-window" },
  { "SUPER + ALT + SHIFT + F", "File manager (cwd)", 'uwsm-app -- nautilus --new-window "$(omarchy-cmd-terminal-cwd)"' },
  { "SUPER + SHIFT + B", "Browser", "omarchy-launch-browser" },
  { "SUPER + SHIFT + ALT + B", "Browser (private)", "omarchy-launch-browser --private" },
  { "SUPER + SHIFT + N", "Editor", "omarchy-launch-editor" },
  { "SUPER + N", "NvimPad", "nvimpad" },
}

for _, binding in ipairs(app_bindings) do
  hl.unbind(binding[1])
  o.bind(binding[1], binding[2], binding[3])
end

local cue_hotkey = '"/home/swoord/swoords-old-pc/workspace/personal projects/cue-linux/scripts/cue-hotkey.js"'
local cue_actions = {
  { "F1", "Cue assist", "assist" },
  { "F2", "Cue say", "say" },
  { "F3", "Cue full screenshot", "shotFull" },
  { "F4", "Cue region screenshot", "shotRegion" },
  { "F5", "Cue hide", "hide" },
  { "F6", "Cue quit", "quit" },
  { "F7", "Cue restore opacity", "restoreOpacity" },
}

for _, binding in ipairs(cue_actions) do
  local keys = "ALT + SHIFT + " .. binding[1]
  hl.unbind(keys)
  o.bind(keys, binding[2], cue_hotkey .. " " .. binding[3])
end

local cue_moves = {
  { "LEFT", -20, 0 },
  { "RIGHT", 20, 0 },
  { "UP", 0, -20 },
  { "DOWN", 0, 20 },
}

for _, binding in ipairs(cue_moves) do
  local keys = "ALT + SHIFT + " .. binding[1]
  hl.unbind(keys)
  o.bind(keys, "Move Cue " .. binding[1]:lower(), hl.dsp.window.move({
    x = binding[2],
    y = binding[3],
    relative = true,
    window = "class:^(cue-linux)$",
  }), { repeating = true })
end
