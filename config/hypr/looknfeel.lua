local theme_name_file = io.open(os.getenv("HOME") .. "/.local/state/omarchy/current/theme.name", "r")
if theme_name_file then
  local theme_name = theme_name_file:read("*l")
  theme_name_file:close()
  if theme_name == "lasthorizon" then
    require("hypr.theme_overrides.lasthorizon")
  end
end

hl.config({
  general = {
    border_size = 2,
    layout = "scrolling",
  },
  decoration = {
    rounding = 8,
    dim_inactive = true,
    dim_strength = 0.15,
    -- The legacy defaults enabled blur; Quattro's defaults disable it.
    blur = {
      enabled = true,
      size = 2,
      passes = 2,
      special = true,
      brightness = 0.60,
      contrast = 0.75,
    },
  },
})

-- Keep the HUD popups' backdrop blur inside its translucent outline.
hl.layer_rule({
  name = "swoord-optic-popups",
  match = { namespace = "^swoord-optic-(clock|signal|system)$" },
  blur = true,
  ignore_alpha = 0.2,
  no_anim = true,
  animation = "none",
})

-- Blur the glass backings on the custom bar and leave empty space transparent.
hl.layer_rule({
  name = "swoord-glass-bar",
  match = { namespace = "^swoord-glass-bar$" },
  blur = true,
  ignore_alpha = 0.20,
  no_anim = true,
  animation = "none",
})
