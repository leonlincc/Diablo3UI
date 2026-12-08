local D3UI = _G.D3UI;
local ART = D3UI.ART;

D3UI.MEDIA = "Interface\\AddOns\\Diablo3UI\\Media\\";
D3UI.FONT = "Interface\\AddOns\\Diablo3UI\\Fonts\\FRIZQT__.ttf";

D3UI.BAR_W = (ART.LEFT.to - ART.LEFT.from + 1)
	+ (ART.MIDDLE.to - ART.MIDDLE.from + 1)
	+ (ART.RIGHT.to - ART.RIGHT.from + 1);
D3UI.BAR_H = ART.CROP_BOTTOM - ART.CROP_TOP + 1;

function D3UI.SlotRect(i, row)
	row = row or ART.ROW_SPELLS;
	return ART.SLOT_X0 + (i - 1) * ART.SLOT_PITCH, ART.ROW_Y[row], ART.SLOT_W, ART.SLOT_H;
end

local TIERS = { { 1e15, "Qa" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "k" } };
function D3UI.Short(n)
	n = tonumber(n) or 0;
	if n < 10000 then

		return string.format("%.0f", n);
	end
	for i = 1, table.getn(TIERS) do
		local base, unit = TIERS[i][1], TIERS[i][2];
		if n >= base * 0.9995 then
			local v = n / base;
			return string.format(v < 9.995 and "%.2f%s" or v < 99.95 and "%.1f%s" or "%.0f%s", v, unit);
		end
	end
	return string.format("%.0f", n);
end

function D3UI.MakeText(parent, size, r, g, b)
	local fs = parent:CreateFontString(nil, "OVERLAY");
	if D3UI.FONT then
		fs:SetFont(D3UI.FONT, size or 12, "");
	end
	fs:SetShadowColor(0, 0, 0, 1);
	fs:SetShadowOffset(1, -1);
	if r then
		fs:SetTextColor(r, g, b);
	end
	return fs;
end

function D3UI.SetIcon(texture, path)
	if not path or path == "" then
		path = "Interface\\Icons\\INV_Misc_QuestionMark";
	end
	texture:SetTexture(path);
	texture:SetTexCoord(0.08, 0.92, 0.08, 0.92);
end

function D3UI.On(prefix, fn)
	if AZS and AZS.On then
		AZS.On(prefix, fn);
		return true;
	end
	return false;
end

local hidBuild = false;

function D3UI.ApplyGameHud()
	local db = D3UI.db;
	if not db then
		return;
	end
	local wantHide = db.enabled and db.hideGameHud;
	if AZS_SetHudShown and AZS_IsHudShown then
		if wantHide then
			if AZS_IsHudShown("build") then
				AZS_SetHudShown("build", false);
				hidBuild = true;
			end
		elseif hidBuild then
			AZS_SetHudShown("build", true);
			hidBuild = false;
		end
	end

	if db.enabled and db.hidePlayerFrame then
		D3UI.SuppressPlayerFrames();
	else
		D3UI.ReleasePlayerFrames();
	end

	if db.enabled and db.target and db.target.hideNative then
		D3UI.SuppressTargetFrames();
	else
		D3UI.ReleaseTargetFrames();
	end
	local dash = _G["AZSDashButton"];
	if dash then

		if not dash.d3uiHooked and dash.HookScript then
			dash.d3uiHooked = true;
			dash:HookScript("OnShow", function(self)
				local d = D3UI.db;
				if d and d.enabled and d.hideGameHud then
					self:Hide();
				end
			end);
		end
		if wantHide and dash.Hide then
			dash:Hide();
		end
	end
end

local restore = CreateFrame("Frame");
restore:RegisterEvent("PLAYER_LOGOUT");
restore:SetScript("OnEvent", function()
	if hidBuild and AZS_SetHudShown then
		AZS_SetHudShown("build", true);
		hidBuild = false;
	end
end);

local PLAYER_FRAMES = {
	"AzerothSurvivorsUnitFramePlayer",
	"AzerothSurvivorsUnitFramePlayerAlternate",
	"PlayerFrame",
};
local hidPlayer = {};
local playerFrames = {};
local scannedAt = -100;

local function Collect()
	for _, name in ipairs(PLAYER_FRAMES) do
		local frame = _G[name];
		if frame and frame.Hide then
			playerFrames[name] = frame;
		end
	end
	local now = GetTime();
	if now - scannedAt < 2 then
		return;
	end
	scannedAt = now;
	for name, value in pairs(_G) do
		if type(name) == "string" and type(value) == "table"
			and string.find(name, "UnitFramePlayer", 1, true)
			and value.Hide and value.IsVisible then
			playerFrames[name] = value;
		end
	end
end

function D3UI.SuppressPlayerFrames()
	local db = D3UI.db;
	if not db or not db.enabled or not db.hidePlayerFrame then
		return;
	end
	Collect();
	for name, frame in pairs(playerFrames) do
		if frame and frame.Hide then

			if not frame.d3uiPlayerHooked and frame.HookScript then
				frame.d3uiPlayerHooked = true;
				frame:HookScript("OnShow", function(self)
					local d = D3UI.db;
					if d and d.enabled and d.hidePlayerFrame then
						hidPlayer[name] = true;
						self:Hide();
					end
				end);
			end

			if frame:IsVisible() then
				frame:Hide();
				hidPlayer[name] = true;
			end
		end
	end
end

function D3UI.ReleasePlayerFrames()
	for name in pairs(hidPlayer) do
		local frame = _G[name] or playerFrames[name];
		if frame and frame.Show then
			frame:Show();
		end
	end
	hidPlayer = {};
end

function D3UI.PlayerFrameNames()
	local out = {};
	for _, name in ipairs(PLAYER_FRAMES) do
		table.insert(out, name);
	end
	for name in pairs(playerFrames) do
		local known = false;
		for _, one in ipairs(PLAYER_FRAMES) do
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
