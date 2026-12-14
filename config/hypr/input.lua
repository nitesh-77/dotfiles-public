hl.config({
	input = {
		kb_layout = "us",
		kb_options = "compose:caps",
		repeat_rate = 40,
		repeat_delay = 250,
		numlock_by_default = true,
		sensitivity = -0.7,
		follow_mouse = 1,
		touchpad = {
			natural_scroll = false,
			clickfinger_behavior = true,
			scroll_factor = 0.4,
		},
	},
})

-- Quattro's input defaults already include the existing terminal scroll rules.
