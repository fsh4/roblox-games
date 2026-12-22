-- K7 numbers used by step 3 (player foundation)
local Config = {
	WALK_SPEED = 16,
	RUN_SPEED = 22,
	SPEED_LIMIT = 24,
	SPEED_CHECK_INTERVAL = 0.5,
	SPEED_SLACK = 6,

	STAMINA_MAX = 100,
	RUN_DRAIN_TIME = 7,
	REGEN_DELAY = 1,
	REGEN_TIME = 9,
	EXHAUST_REST = 6,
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
	WHISTLE_COOLDOWN = 3,
}

-- D2 / E1 / E2: camels (stud/s, seconds)
Config.CAMEL = {
	WALK = 16,
	TROT = 24,
	GALLOP = 34,
	BACK = 6, -- reversing under a rider
	GALLOP_TIME = 60, -- fatigue fills in a minute of gallop ...
	TROT_TIME = 600, -- ... or about 10 min of trot
	TIRED_UNTIL = 65, -- once full, forced walk until fatigue drops below this (v49: about 15 s of walking)
	RECOVER_WALK = 45, -- seconds to empty fatigue while walking
	RECOVER_REST = 15, -- ... while standing or kneeling
	LEAD_GAP = 9, -- a led camel stops this far behind its leader
	WHISTLE_GAP = 7,
	WHISTLE_TIME = 25, -- gives up after this long (plus the time the walk takes)
	WHISTLE_RANGE = 420, -- farther than this the camel does not hear you; it never jumps to you
	LEAD_BREAK = 90, -- the rope slips if the leader gets this far away
	STUCK_TIME = 5, -- no progress for 5 s -> hop 10 studs toward the target (E1)
	STUCK_HOP = 10,
	IDLE_TO_REST = 40, -- standing idle this long -> kneels down to rest
	LINE_GAP = 2.4, -- katar: open sand between a tied camel's nose and the tail in front
	LINE_MAX = 4, -- camels in one line
	LINE_REACH = 14, -- tie on: your camel's head within this of the other camel's tail
	LINE_BREAK = 48, -- a tied camel this far behind its place for LINE_SNAP seconds slips the rope
	LINE_SNAP = 3,
	LINE_HEAD = 0.92, -- the head of a line keeps under its slowest camel's speed times this
	LINE_SHARE = 2, -- feed points a second that flow from the fullest camel in a line to the emptiest
	LINE_DRAIN = 0.85, -- a camel walking in a line tires less
	KNEEL_TIME = 1.2,
	RISE_TIME = 1.2,
	TURN_RATE = 200, -- deg/s
	ACCEL = 40, -- stud/s^2
	SPEED_SLACK = 5,
	COLLIDER = Vector3.new(3.2, 6.4, 7.2),
	SEAT = Vector3.new(0, 8.8, 0.2), -- model space: origin between the feet, front = -Z
	PILLION = Vector3.new(0, 8.1, 2.5), -- model space: a friend's seat behind the rider
	LEAD_RING = Vector3.new(0, 7.57, -6.18),
	LINE_BACK = Vector3.new(0, 5.2, 3.5), -- model space: where the rope of the camel behind is tied
	LEAD_POINT = Vector3.new(0, 1.5, -6.5), -- Root space: Lead prompt in front of the head
	CALL_NEAR = 16, -- the CALL button shows from here out to where the camel can still hear you
	RIDE_NEAR = 11, -- the RIDE button shows this close to a camel
	LEAD_FOR_LINE = 60, -- Lead shows on your camel only while another traveller's camel is this close
	LINE_MARK = 40, -- leading: the free place behind a line this close is marked on the sand
	RIDE_POINT = Vector3.new(0, 1.5, 1), -- Root space: Ride prompt at the saddle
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

-- caravan zones in the lobby (C2.2): step on a carpet to join, the caravan sets out when the timer ends
Config.CARAVAN = {
	SIZE = 4,
	WAIT = 30, -- someone leads the carpet
	FULL_WAIT = 5, -- the carpet is full
	READY_WAIT = 3, -- everyone pressed Ready
	ZONE_HALF = 4.8, -- half width of the carpet plinth, studs
	RETRY = 10, -- teleport failed: try again after this
	START_WAIT = 3, -- the leader pressed START
	BOUNCE = 2.5, -- a refused traveller is not asked again for this long
}

-- lobby (Kervan Hani) vs journey servers: survival HUD, running and the camel call exist only on a journey
-- Robux developer products (made through Open Cloud on this universe)
Config.PRODUCTS = {
	SelfRevive = 3746878221, -- 19 Robux: get up on your own once a caravan, with full health
}

function Config.isJourney(): boolean
	return game:GetService("Workspace"):GetAttribute("Mode") == "Journey"
end

return Config
