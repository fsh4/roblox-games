-- K7 numbers used by step 3 (player foundation)
local Config = {
	WALK_SPEED = 16,
	RUN_SPEED = 22,
	SPEED_LIMIT = 24,
	SPEED_CHECK_INTERVAL = 0.5,
	SPEED_SLACK = 6,

	STAMINA_MAX = 100,
	RUN_DRAIN_TIME = 8,
	REGEN_DELAY = 1,
	REGEN_TIME = 5,
	EXHAUST_REST = 5,
	HUNGER_STAMINA_FACTOR = 0.5,

	START_SILVER = 100,
	DATA_VERSION = 1,
	STORE_NAME = "KervanProfile_v1",
	LOCK_TIMEOUT = 1800,
	LOCK_RETRIES = 5,
	LOCK_RETRY_WAIT = 6,
	AUTOSAVE_INTERVAL = 120,

	RUN_INTENT_RATE = 20,
	SETTING_RATE = 10,
}

-- every setting: default + what the server accepts
Config.SETTINGS = {
	{ key = "VolumeMusic", group = "Sound", label = "Music", kind = "slider", default = 0.7, min = 0, max = 1 },
	{ key = "VolumeSounds", group = "Sound", label = "Sound effects", kind = "slider", default = 1, min = 0, max = 1 },
	{ key = "CameraShake", group = "Display", label = "Camera shake", kind = "toggle", default = true },
	{ key = "StormEffects", group = "Display", label = "Sandstorm effects", kind = "toggle", default = true },
	{ key = "Hints", group = "Controls", label = "Show tips", kind = "toggle", default = true },
	{ key = "TouchSize", group = "Controls", label = "Button size", kind = "choice", default = "Medium", choices = { "Small", "Medium", "Large" }, device = "touch" },
	{ key = "Vibration", group = "Controls", label = "Vibration", kind = "toggle", default = true, device = "touch" },
	{ key = "LargeText", group = "Accessibility", label = "Large text", kind = "toggle", default = false },
	{ key = "Subtitles", group = "Accessibility", label = "Subtitles", kind = "toggle", default = true },
	{ key = "ShapeAlerts", group = "Accessibility", label = "Colorblind mode", kind = "toggle", default = false },
}
Config.SETTING_GROUPS = { "Sound", "Display", "Controls", "Accessibility" }

local byKey = {}
for _, s in Config.SETTINGS do
	byKey[s.key] = s
end
Config.SETTING_BY_KEY = byKey

function Config.defaultSettings()
	local out = {}
	for _, s in Config.SETTINGS do
		out[s.key] = s.default
	end
	return out
end

-- returns the cleaned value, or nil when the value is not allowed
function Config.validateSetting(key, value)
	local s = byKey[key]
	if not s then
		return nil
	end
	if s.kind == "toggle" then
		return if type(value) == "boolean" then value else nil
	elseif s.kind == "slider" then
		if type(value) ~= "number" or value ~= value then
			return nil
		end
		return math.clamp(math.floor(value * 100 + 0.5) / 100, s.min, s.max)
	elseif s.kind == "choice" then
		if type(value) ~= "string" then
			return nil
		end
		for _, c in s.choices do
			if c == value then
				return value
			end
		end
	end
	return nil
end

return Config
