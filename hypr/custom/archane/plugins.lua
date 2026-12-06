if hl.plugin.hyprglass then
	local hg = hl.plugin.hyprglass

	hg.config({
		enabled = true,
		default_theme = "dark",
		default_preset = "archane",
		layers = { enabled = true },
	})

	-- Tuned for notch mode with shell transparency on: translucent Material
	-- surfaces sit directly on the glass, so distortion/aberration are kept
	-- subtle (text stays readable), the glass is smoother and slightly
	-- dimmer, and color handling is neutral so the Material You palette
	-- reads true. The tint is pushed at runtime from the live theme by the
	-- shell's HyprGlass service (services/HyprGlass.qml).
	local function tint(color, alpha)
		return tonumber(color:match("%x%x%x%x%x%x"), 16) * 256 + math.floor(alpha * 255 + 0.5)
	end
	hg.preset("archane", {
		blur_strength = 0.9,
		blur_iterations = 1,
		lens_distortion = 0.15,
		refraction_strength = 1.5,
		chromatic_aberration = 0.25,
		fresnel_strength = 0.3,
		specular_strength = 0.5,
		glass_opacity = 0.98,
		edge_thickness = 0.04,
		tint_color = tint("000000", 0.4),
		adaptive_dim = 0.35,
		--adaptive_boost = 0.3,
		brightness = 1.05,
		contrast = 1.15,
		saturation = 1.0,
	})
end
