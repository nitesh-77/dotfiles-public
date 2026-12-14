dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")

-- Keep core desktop shortcuts without restoring removed preinstalled-app shortcuts.
omarchy_preinstalled_bindings = false

require("default.hypr.omarchy")
require("hypr.monitors")
require("hypr.input")
require("hypr.bindings")
require("hypr.looknfeel")
require("hypr.autostart")
require("default.hypr.toggles")

hl.config({ xwayland = { force_zero_scaling = true } })

o.window("qemu", { workspace = "5" })
o.window("nvimpad", { float = true, size = { 640, 420 }, center = true })
o.window("wispr-flow", { pin = true, no_shadow = true, no_blur = true, no_anim = true })
o.window("^(cue-linux)$", {
  float = true,
  pin = true,
  border_size = 0,
  rounding = 0,
  no_shadow = true,
  no_blur = true,
  no_anim = true,
})
