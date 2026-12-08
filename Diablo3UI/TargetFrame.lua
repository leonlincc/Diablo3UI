local D3UI = _G.D3UI;

local BAR_WIDTH = 187;
local POWER_HEIGHT = 3;
local DEBUFF_GAP = 4;
local ENEMY = { 0.80, 0.22, 0.22 };
local FLAT = "Interface\\ChatFrame\\ChatFrameBackground";
local DEBUFFS = 8;

local CLASS_OVERRIDES = {
	SHAMAN = { r = 0.00, g = 0.44, b = 0.87 },
};

local POWER_COLORS = {
	[0] = { 0.25, 0.50, 1.00 },
	[1] = { 0.85, 0.20, 0.20 },
	[2] = { 1.00, 0.55, 0.15 },
	[3] = { 1.00, 0.90, 0.25 },
};

local function AddBorder(frame)
	local border = frame:CreateTexture(nil, "BACKGROUND");
	border:SetTexture(FLAT);
	border:SetVertexColor(0, 0, 0, 1);
	border:SetPoint("TOPLEFT", frame, "TOPLEFT", -1, 1);
	border:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 1, -1);
	return border;
end

local function AddBacking(frame, layer)
	local backing = frame:CreateTexture(nil, layer or "BORDER");
	backing:SetTexture(FLAT);
	backing:SetVertexColor(0.09, 0.09, 0.11, 1);
	backing:SetAllPoints(frame);
	return backing;
end

local function FlatBar(parent, width, height)
	local bar = CreateFrame("StatusBar", nil, parent);
	bar:SetWidth(width);
	bar:SetHeight(height);
	bar:SetStatusBarTexture(FLAT);
	bar:SetMinMaxValues(0, 1);
	AddBorder(bar);
	AddBacking(bar);
	return bar;
end

local function Text(parent, size, point, x, y)
	local text = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal");
	local path = text:GetFont();
	if path then
		text:SetFont(path, size, "OUTLINE");
	end
	text:SetPoint(point, parent, point, x, y);
	return text;
end

local SIZES = { { 1000000000000, "T" }, { 1000000000, "B" }, { 1000000, "M" }, { 1000, "k" } };

local function Figures(scaled, decimals)
	local text = string.format("%." .. decimals .. "f", scaled);
	text = string.gsub(text, "(%.%d-)0+$", "%1");
	return (string.gsub(text, "%.$", ""));
end

local function Abbrev(value)
	value = tonumber(value) or 0;
	local sign = "";
	if value < 0 then
		sign, value = "-", -value;
	end
	for index = 1, table.getn(SIZES) do
		local size = SIZES[index];
		if value >= size[1] then
			local scaled = value / size[1];
			local decimals = scaled < 10 and 2 or 1;
			local step = decimals == 2 and 100 or 10;
			scaled = math.floor(scaled * step + 0.5) / step;

			if scaled >= 1000 and index > 1 then
				size = SIZES[index - 1];
				scaled = math.floor(value / size[1] * 100 + 0.5) / 100;
				decimals = 2;
			end
			return sign .. Figures(scaled, decimals) .. size[2];
		end
	end
	return sign .. tostring(math.floor(value + 0.5));
end

local function HealthText(hp, hpm, style)
	hp, hpm = tonumber(hp) or 0, tonumber(hpm) or 0;
	if style == "absolute" then
		return Abbrev(hp);
	elseif style == "both" then
		return Abbrev(hp) .. " / " .. Abbrev(hpm);
	elseif style == "absolutePercent" then
		return Abbrev(hp) .. " | " .. (hpm > 0 and math.floor(hp / hpm * 100 + 0.5) or 0) .. "%";
	end
	return (hpm > 0 and math.floor(hp / hpm * 100 + 0.5) or 0) .. "%";
end

local function HealthColor(unit)
	if UnitIsPlayer(unit) then
		local _, class = UnitClass(unit);
		local color = class and (CLASS_OVERRIDES[class] or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]));
		if color then
			return color.r, color.g, color.b;
		end
		return 0.6, 0.6, 0.6;
	end
	return ENEMY[1], ENEMY[2], ENEMY[3];
end

local target;
local debuffs = {};
local debuffRow;

local function BuildFrame()
	local frame = CreateFrame("Button", "Diablo3UITarget", UIParent);
	frame:SetWidth(BAR_WIDTH);
	frame:SetFrameStrata("MEDIUM");
	frame.unit = "target";

	frame.health = FlatBar(frame, BAR_WIDTH, 16);
	frame.health:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0);

	frame.power = FlatBar(frame, BAR_WIDTH, POWER_HEIGHT);
	frame.power:SetPoint("TOP", frame.health, "BOTTOM", 0, -1);

	frame.texts = CreateFrame("Frame", nil, frame.health);
	frame.texts:SetAllPoints(frame.health);
	frame.texts:SetFrameLevel(frame.health:GetFrameLevel() + 2);

	frame.name = Text(frame.texts, 10, "LEFT", 5, 0);

	frame.nameRoom = BAR_WIDTH - 44;
	frame.name:SetWidth(frame.nameRoom);
	frame.name:SetHeight(12);
	frame.name:SetJustifyH("LEFT");
	frame.name:SetTextColor(1, 1, 1);

	frame.value = Text(frame.texts, 10, "RIGHT", -5, 0);
	frame.value:SetTextColor(1, 1, 1);

	frame:RegisterForClicks("LeftButtonUp", "RightButtonUp");
	frame:SetScript("OnClick", function()
		if arg1 == "RightButton" and TargetFrameDropDown then
			ToggleDropDownMenu(1, nil, TargetFrameDropDown, "cursor");
		else
			TargetUnit("target");
		end
	end);

	debuffRow = CreateFrame("Frame", "Diablo3UITargetDebuffs", frame);
	debuffRow:SetWidth(DEBUFFS * 21 - 3);
	debuffRow:SetHeight(18);
	debuffRow:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, -DEBUFF_GAP);
	for index = 1, DEBUFFS do
		local icon = CreateFrame("Frame", nil, debuffRow);
		icon:SetWidth(18);
		icon:SetHeight(18);
		icon:SetPoint("BOTTOMLEFT", debuffRow, "BOTTOMLEFT", (index - 1) * 21, 0);
		AddBorder(icon);

		icon.texture = icon:CreateTexture(nil, "ARTWORK");
		icon.texture:SetAllPoints(icon);
		icon.texture:SetTexCoord(0.08, 0.92, 0.08, 0.92);

		icon.count = Text(icon, 9, "BOTTOMRIGHT", -1, 1);
		icon:Hide();
		debuffs[index] = icon;
	end

	frame:Hide();
	return frame;
end

local function UpdateDebuffs()
	for index = 1, DEBUFFS do
		local texture, count = UnitDebuff("target", index);
		local icon = debuffs[index];
		if texture then
			icon.texture:SetTexture(texture);
			icon.count:SetText(count and count > 1 and count or "");
			icon:Show();
		else
			icon:Hide();
		end
	end
end

local function UpdateUnitFrame(frame)
	local unit = frame.unit;
	if not UnitExists(unit) then
		frame:Hide();
		return;
	end
	frame:Show();

	local health, healthMax = UnitHealth(unit), UnitHealthMax(unit);
	local share = healthMax > 0 and health / healthMax or 0;
	local r, g, b = HealthColor(unit);
	frame.health:SetValue(share);
	frame.health:SetStatusBarColor(r, g, b, 1);

	local hp, hpm, style = health, healthMax, "absolutePercent";
	if AZS_TARGET and AZS_TARGET.name == UnitName(unit) and (tonumber(AZS_TARGET.hpm) or 0) > 0 then
		hp, hpm = AZS_TARGET.hp, AZS_TARGET.hpm;
	elseif healthMax == 100 then
		style = "percent";
	end
	local room = BAR_WIDTH - 44;
	if style == "both" or style == "absolutePercent" then
		room = BAR_WIDTH - 82;
	elseif style == "absolute" then
		room = BAR_WIDTH - 52;
	end
	if room ~= frame.nameRoom then
		frame.nameRoom = room;
		frame.shownName = nil;
	end

	local name = UnitName(unit) or "";
	if name ~= frame.shownName then
		frame.shownName = name;
		frame.name:SetWidth(0);
		frame.name:SetText(name);
		if frame.name:GetStringWidth() > frame.nameRoom then
			local _, _, first = string.find(name, "^(%S+)");
			frame.name:SetText(first or name);
		end
		frame.name:SetWidth(frame.nameRoom);
	end

	if UnitIsDead(unit) or UnitIsGhost(unit) then
		frame.value:SetText((type(AZS_L) == "table" and AZS_L["Dead"]) or D3UI.L["Dead"]);
		frame.value:SetTextColor(1, 1, 1);
	else
		frame.value:SetText(HealthText(hp, hpm, style));
		frame.value:SetTextColor(1, 1, 1);
	end

	local power, powerMax = UnitMana(unit), UnitManaMax(unit);
	if powerMax > 0 then
		local color = POWER_COLORS[UnitPowerType(unit)] or POWER_COLORS[0];
		frame.power:SetValue(power / powerMax);
		frame.power:SetStatusBarColor(color[1], color[2], color[3], 1);
	else
		frame.power:SetValue(0);
	end
end

function D3UI.CreateTargetFrame()
	if target then
		return target;
	end
	target = BuildFrame();
	D3UI.targetFrame = target;
	D3UI.PlaceTargetFrame();
	return target;
end

local function ApplySize()
	local cfg = D3UI.db and D3UI.db.target or {};
	local barH = tonumber(cfg.barHeight) or 16;
	if barH < 12 then
		barH = 12;
	end
	target:SetWidth(BAR_WIDTH);
	target:SetHeight(barH + 1 + POWER_HEIGHT);
	target.health:SetWidth(BAR_WIDTH);
	target.health:SetHeight(barH);
	target.power:ClearAllPoints();
	target.power:SetPoint("TOP", target.health, "BOTTOM", 0, -1);
	target.shownName = nil;
end

function D3UI.PlaceTargetFrame()
	if not target then
		return;
	end
	local cfg = D3UI.db and D3UI.db.target;
	if not cfg then
		return;
	end
	ApplySize();
	local h = UIParent:GetHeight() or 0;
	target:ClearAllPoints();
	target:SetPoint("CENTER", UIParent, "BOTTOM", 0, h * (tonumber(cfg.height) or 0.3556));
	target:SetScale(tonumber(cfg.scale) or 1);

	if cfg.clickable == false then
		target:EnableMouse(false);
	else
		target:EnableMouse(true);
	end
end

function D3UI.ApplyTargetStyle()
	if not target then
		return;
	end
	D3UI.PlaceTargetFrame();
	local db = D3UI.db;
	if not db or not db.enabled or not db.target or not db.target.show then
		target:Hide();
	end
end

local elapsed = 0;
function D3UI.UpdateTargetFrame(dt)
	local db = D3UI.db;
	if not target or not db or not db.target then
		return;
	end
	elapsed = elapsed + (dt or 0);
	if elapsed < 0.05 then
		return;
	end
	elapsed = 0;
	if not db.enabled or not db.target.show then
		if target:IsShown() then
			target:Hide();
		end
		return;
	end
	UpdateUnitFrame(target);
	if UnitExists("target") then
		UpdateDebuffs();
	end
end

local TARGET_FRAMES = {
	"AzerothSurvivorsUnitFrameTarget",
	"AzerothSurvivorsUnitFrameToT",
	"TargetFrame",
	"TargetFrameToT",
};
local hidTarget = {};
local targetFrames = {};
local scannedAt = -100;

local function Collect()
	for _, name in ipairs(TARGET_FRAMES) do
		local frame = _G[name];
		if frame and frame.Hide then
			targetFrames[name] = frame;
		end
	end
	local now = GetTime();
	if now - scannedAt < 2 then
		return;
	end
	scannedAt = now;
	for name, value in pairs(_G) do
		if type(name) == "string" and type(value) == "table"
			and string.find(name, "UnitFrameTarget", 1, true)
			and value.Hide and value.IsVisible then
			targetFrames[name] = value;
		end
	end
end

function D3UI.SuppressTargetFrames()
	local db = D3UI.db;
	if not db or not db.enabled or not db.target or not db.target.hideNative then
		return;
	end
	Collect();
	for name, frame in pairs(targetFrames) do
		if frame and frame.Hide then

			if not frame.d3uiTargetHooked and frame.HookScript then
				frame.d3uiTargetHooked = true;
				frame:HookScript("OnShow", function(self)
					local d = D3UI.db;
					if d and d.enabled and d.target and d.target.hideNative then
						hidTarget[name] = true;
						self:Hide();
					end
				end);
			end

			if frame:IsVisible() then
				frame:Hide();
				hidTarget[name] = true;
			end
		end
	end
end

function D3UI.ReleaseTargetFrames()
	for name in pairs(hidTarget) do
		local frame = _G[name] or targetFrames[name];
		if frame and frame.Show then
			frame:Show();
		end
	end
	hidTarget = {};
end

function D3UI.TargetFrameNames()
	local out = {};
	for _, name in ipairs(TARGET_FRAMES) do
		table.insert(out, name);
	end
	for name in pairs(targetFrames) do
		local known = false;
		for _, one in ipairs(TARGET_FRAMES) do
			if one == name then
				known = true;
				break;
			end
		end
		if not known then
			table.insert(out, name);
		end
	end
	return out;
end
