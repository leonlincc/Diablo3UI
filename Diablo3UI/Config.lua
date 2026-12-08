local D3UI = _G.D3UI or {};
_G.D3UI = D3UI;

local ART = {
	TEXTURE_W = 512, TEXTURE_H = 256,
	CROP_TOP = 168, CROP_BOTTOM = 239,
	LEFT = { from = 0, to = 66 },
	MIDDLE = { from = 67, to = 256 },
	RIGHT = { from = 439, to = 511 },
	SLOT_PITCH = 31,
	SLOT_W = 27, SLOT_H = 25,
	SLOT_X0 = 71,
	ROW_Y = { 10, 41 },

	ROW_GEAR = 1,
	ROW_SPELLS = 2,
};

D3UI.ART = ART;

D3UI.CONFIG_VERSION = 13;

D3UI.DEFAULTS = {

	enabled = true,

	locale = "auto",

	hideGameHud = true,

	hidePlayerFrame = true,

	scale = 1.15,

	anchor = { point = "BOTTOM", relPoint = "BOTTOM", x = 0, y = 0 },

	orb = {
		size = 110,

		slotGap = 2,

		centerY = 48.55,
		left = {
			source = "health",
			fill = { 0.80, 0.08, 0.08 },
			galaxy = { 0.62, 0.62, 0.62 },
		},
		right = {
			source = "shield",
			fill = { 0.05, 0.38, 0.95 },
			galaxy = { 0.34, 0.50, 0.62 },
		},

		lowHealth = 0.25,

		galaxySpin = { 58, 29, 16 },

		galaxyAlpha = 0.28,
	},

	decor = {
		show = true,
		widthRatio = 2.13,
		push = { left = 4, right = 7 },

		lift = 6.45,
	},

	text = {
		show = true,

		size = 15,
	},

	spells = {
		slots = 6,
		showRank = true,
		showCooldown = true,
	},

	gear = {
		slots = 6,
		showRank = true,
	},

	xp = {
		show = true,
		width = 194,
		height = 8,
		offsetX = -3,
		offsetY = 2,
		color = { 0.62, 0.18, 0.90 },
		showText = true,
		textSize = 8,
	},

	buffs = {
		show = true,
		size = 22,
		gap = 2,
		max = 20,
		perRow = 10,
		debuffs = true,
		offsetX = 0,
		offsetY = 3,
	},

	results = {
		move = true,

		height = 0.1944,

		strata = "DIALOG",
	},

	target = {
		show = true,
		hideNative = true,

		height = 0.3556,

		barHeight = 16,

		scale = 1,

		clickable = true,
	},

	shield = {
		dynamicCap = true,

		minCap = 1,
	},
};

function D3UI.InitDB()
	local db = _G.Diablo3UI_DB;
	if type(db) ~= "table" or tonumber(db.version) ~= D3UI.CONFIG_VERSION then
		db = {};
		_G.Diablo3UI_DB = db;
	end
	local function Merge(dst, src)
		for k, v in pairs(src) do
			if type(v) == "table" then
				if type(dst[k]) ~= "table" then
					dst[k] = {};
				end
				Merge(dst[k], v);
			elseif dst[k] == nil then
				dst[k] = v;
			end
		end
	end
	Merge(db, D3UI.DEFAULTS);

	db.version = D3UI.CONFIG_VERSION;
	D3UI.db = db;
	return db;
end

function D3UI.ResetDB()
	_G.Diablo3UI_DB = nil;
	return D3UI.InitDB();
end
