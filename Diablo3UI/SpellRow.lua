local D3UI = _G.D3UI;

local slots = {};
local kept = {};
local released = false;

local function ShouldHide()
	return D3UI.db and D3UI.db.enabled and D3UI.db.hideGameHud and not released;
end

local function RacialSet()
	local set = {};
	local races = AZS_GEN and AZS_GEN.races;
	if type(races) ~= "table" then
		return set;
	end
	for _, race in ipairs(races) do
		if type(race) == "table" then
			if race.key then
				set[tostring(race.key)] = true;
			end
			local aura = tonumber(race.spell);
			if aura then
				set["id:" .. tostring(aura)] = true;
			end
			for _, r in ipairs(race.racials or {}) do
				if type(r) == "table" and r.key then
					set[tostring(r.key)] = true;
				end
			end
		end
	end
	return set;
end

local function IsRacial(entry, set, isLast)
	if type(entry) ~= "table" then
		return false;
	end
	if entry.key and set[tostring(entry.key)] then
		return true;
	end
	if not isLast then
		return false;
	end
	local id = tonumber(entry.spell);
	return id ~= nil and set["id:" .. tostring(id)] == true;
end

local function SpellList()
	local out, set = {}, RacialSet();
	local all = AZS_SPELLS or {};
	local count = table.getn(all);
	for i = 1, count do
		local s = all[i];
		if type(s) == "table" and not IsRacial(s, set, i == count) then
			table.insert(out, s);
		end
	end
	return out;
end

local genIcons;
local function GenIcon(key)
	if not genIcons then
		genIcons = {};
		local groups = AZS_GEN and AZS_GEN.spells;
		if type(groups) == "table" then
			for _, list in pairs(groups) do
				for _, sp in ipairs(list or {}) do
					if type(sp) == "table" and sp.icon then
						if sp.key then
							genIcons[tostring(sp.key)] = sp.icon;
						end
						if sp.name then
							genIcons[tostring(sp.name)] = sp.icon;
						end
					end
				end
			end
		end
	end
	return key and genIcons[tostring(key)] or nil;
end

local function SpellIcon(s)
	local id = tonumber(s.spell);
	if id and id > 0 then
		local _, _, icon = GetSpellInfo(id);
		if icon then
			return icon;
		end
	end
	local key = s.key and tostring(s.key) or nil;
	local form = key and AZS_SPELLFORMS and tonumber(AZS_SPELLFORMS[key]);
	if form and form > 0 then
		local _, _, icon = GetSpellInfo(form);
		if icon then
			return icon;
		end
	end
	local gen = GenIcon(key);
	if gen then
		return "Interface\\Icons\\" .. gen;
	end
	return "Interface\\Icons\\INV_Misc_QuestionMark";
end

local function SpellName(s)
	local id = tonumber(s.spell);
	local nm;
	if id and id > 0 then
		nm = (AZS_SpellName and AZS_SpellName(id)) or (GetSpellInfo and GetSpellInfo(id));
	end
	if not nm or nm == "" then
		nm = tostring(s.key or "?");
	end
	return nm;
end

local function SpellTipLines(s)
	local lines = {};
	local name = SpellName(s);
	local rank = tonumber(s.rank) or 0;
	table.insert(lines, { rank > 0 and string.format(D3UI.L["%s (rank %d)"], name, rank) or name, 1, 1, 1 });

	local key = s.key and tostring(s.key) or nil;
	if BDPicker and BDPicker.SpellFactLines then

		local ok, out = pcall(BDPicker.SpellFactLines, key or name);
		if ok and type(out) == "table" and table.getn(out) > 0 then
			for _, l in ipairs(out) do
				table.insert(lines, l);
			end
			return lines;
		end
	end

	local cdmax = tonumber(s.cdmax);
	if cdmax and cdmax > 0 then
		local cdText = (cdmax == math.floor(cdmax)) and string.format("%d", cdmax) or string.format("%.1f", cdmax);

		table.insert(lines, { string.format(D3UI.L["Base value: cooldown %ss"], cdText), 0.84, 0.74, 0.51, true });
	end
	local tip = key and AZS_SPELLTIPS and AZS_SPELLTIPS[key];
	if tip and tip ~= "" then
		local first = true;
		for line in string.gmatch(tostring(tip) .. "\n", "(.-)\n") do
			if line ~= "" then

				table.insert(lines, { first and string.format(D3UI.L["Effect: %s"], line) or line, 0.78, 0.78, 0.78 });
				first = false;
			end
		end
	else
		table.insert(lines, { D3UI.L["Effect: no text for this spell yet"], 0.55, 0.55, 0.55 });
	end
	return lines;
end

D3UI.SpellList = SpellList;
D3UI.SpellIcon = SpellIcon;
D3UI.SpellTipLines = SpellTipLines;

local function FindButton(id)
	return _G["ActionButton" .. id]
		or _G["AzerothSurvivorsActionBar1Button" .. id]
		or _G["BonusActionButton" .. id];
end

local function ButtonHasIcon(button)
	if not button or not button.IsVisible or not button:IsVisible() then
		return false;
	end
	local name = button.GetName and button:GetName();
	if not name then
		return false;
	end
	local icon = _G[name .. "Icon"];
	if not icon or not icon.GetTexture then
		return false;
	end
	local path = icon:GetTexture();
	return path ~= nil and path ~= "";
end

local function StyleButton(button)
	local name = button:GetName();
	if not name then
		return;
	end
	local normal = _G[name .. "NormalTexture"];
	if normal then
		normal:SetAlpha(0);
	end
	local icon = _G[name .. "Icon"];
	if icon then
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92);
	end
	local hotkey = _G[name .. "HotKey"];
	if hotkey then
		hotkey:SetAlpha(0);
	end
end

local hookedUpdate = false;
local function HookActionButtonUpdate()
	if hookedUpdate or not ActionButton_Update then
		return;
	end
	hookedUpdate = true;
	local stock = ActionButton_Update;
	ActionButton_Update = function()
		stock();
		if this and this.d3uiKept then
			StyleButton(this);
		end
	end;
end

local function PlaceButton(button, slotIndex)
	local x, y, w, h = D3UI.SlotRect(slotIndex, D3UI.ART.ROW_SPELLS);
	button:ClearAllPoints();
	button:SetParent(D3UI.bar);
	button:SetPoint("TOPLEFT", D3UI.bar, "TOPLEFT", x, -y);
	button:SetWidth(w);
	button:SetHeight(h);
	button.d3uiKept = true;
	StyleButton(button);
end

local function SetCooldown(cool, start, duration)
	if CooldownFrame_SetTimer then
		pcall(CooldownFrame_SetTimer, cool, start, duration, true);
	end
	if cool.SetCooldown then
		pcall(cool.SetCooldown, cool, start, duration);
	end
	cool:Show();
end

local function ClearCooldown(cool)
	if CooldownFrame_SetTimer then
		pcall(CooldownFrame_SetTimer, cool, 0, 0, false);
	end
	if cool.SetCooldown then
		pcall(cool.SetCooldown, cool, 0, 0);
	end
	cool:Hide();
end

local function MakeSlot(index, parent)
	local x, y, w, h = D3UI.SlotRect(index, D3UI.ART.ROW_SPELLS);
	local f = CreateFrame("Frame", nil, parent);
	f:SetWidth(w);
	f:SetHeight(h);
	f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y);

	f.icon = f:CreateTexture(nil, "ARTWORK");
	f.icon:SetAllPoints(f);
	f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92);
	f.icon:Hide();

	local ok, cool = pcall(CreateFrame, "Cooldown", nil, f, "CooldownFrameTemplate");
	if not ok or not cool then
		ok, cool = pcall(CreateFrame, "Cooldown", nil, f);
	end
	if cool then
		cool:SetAllPoints(f);
		cool:SetFrameLevel(f:GetFrameLevel() + 1);

		pcall(function() cool:EnableMouse(false); end);
		cool:Hide();
		f.cool = cool;
	end

	local textLayer = CreateFrame("Frame", nil, f);
	textLayer:SetAllPoints(f);
	textLayer:SetFrameLevel(f:GetFrameLevel() + 2);
	textLayer:EnableMouse(false);

	f.rank = D3UI.MakeText(textLayer, 11, 1, 0.82, 0.2);
	f.rank:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1);

	f.cd = D3UI.MakeText(textLayer, 17, 1, 1, 1);
	f.cd:SetPoint("CENTER", f, "CENTER", 0, 0);

	f:EnableMouse(true);
	f:SetScript("OnEnter", function(self)
		local s = self.spell;
		if not s then
			return;
		end
		D3UI.TipShow(self, D3UI.SpellTipLines(s));
	end);
	f:SetScript("OnLeave", function()
		D3UI.TipHide();
	end);

	f.spell = nil;
	f.coolStart, f.coolTotal = nil, nil;
	return f;
end

local STOCK_ART = {
	"MainMenuBarTexture0", "MainMenuBarTexture1", "MainMenuBarTexture2", "MainMenuBarTexture3",
	"MainMenuBarLeftEndCap", "MainMenuBarRightEndCap",
	"ActionBarUpButton", "ActionBarDownButton", "MainMenuBarPageNumber",
	"MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot",
	"CharacterBag2Slot", "CharacterBag3Slot", "KeyRingButton",
	"MainMenuBarPerformanceBarFrame",
	"BonusActionBarTexture0", "BonusActionBarTexture1",
	"MainMenuXPBarTexture0", "MainMenuXPBarTexture1", "MainMenuXPBarTexture2", "MainMenuXPBarTexture3",
	"ExhaustionTick",

	"AZS_MainMenuBarTexture4", "AZS_RacialRim",
};

local GAME_BUILD = { "AZSSpellBar", "AZSGearRow" };

local function GameBars()
	local list = {};
	for i = 1, 8 do
		local f = _G["AzerothSurvivorsActionBar" .. i];
		if f then
			table.insert(list, f);
		end
	end
	return list;
end

local function HideObject(object)
	if object and object.Hide then
		object:Hide();
	end
end

local function SealShow(name)
	local object = _G[name];
	if object and object.Hide then
		object:Hide();
		object.Show = function() end;
	end
end

local function SuppressGameBars()
	released = false;
	for _, name in ipairs(STOCK_ART) do
		HideObject(_G[name]);
	end
	for _, name in ipairs(GAME_BUILD) do
		HideObject(_G[name]);
	end

	for _, bar in ipairs(GameBars()) do
		HideObject(bar);
	end

	for _, name in ipairs({ "MainMenuBar", "MainMenuBarArtFrame" }) do
		local frame = _G[name];
		if frame then
			if frame.EnableMouse then
				frame:EnableMouse(false);
			end
			HideObject(frame);
		end
	end

	SealShow("MainMenuBarExpText");
	SealShow("MainMenuBarMaxLevelBar");
	SealShow("ReputationWatchBar");

	for _, name in ipairs({ "ToggleBackpack", "OpenBackpack", "ToggleBag", "OpenBag", "OpenAllBags", "ToggleKeyRing" }) do
		if _G[name] ~= nil then
			_G[name] = function() end;
		end
	end
end
D3UI.SuppressGameBars = SuppressGameBars;

function D3UI.ReleaseSpellRow()
	released = true;
	for _, name in ipairs(STOCK_ART) do
		local object = _G[name];
		if object and object.Show then
			object:Show();
		end
	end
	for _, name in ipairs(GAME_BUILD) do
		local object = _G[name];
		if object and object.Show then
			object:Show();
		end
	end
	for _, bar in ipairs(GameBars()) do
		bar:Show();
	end
	for _, name in ipairs({ "MainMenuBar", "MainMenuBarArtFrame" }) do
		local frame = _G[name];
		if frame then
			frame:Show();
			if frame.EnableMouse then
				frame:EnableMouse(true);
			end
		end
	end
	for _, name in ipairs({ "MainMenuBarExpText", "MainMenuBarMaxLevelBar", "ReputationWatchBar" }) do
		local object = _G[name];
		if object then
			object.Show = nil;
			object:Show();
		end
	end
	for id, button in pairs(kept) do
		button.d3uiKept = nil;
		button:SetParent(UIParent);
		button:ClearAllPoints();
	end
	kept = {};
end

function D3UI.CreateSpellRow(parent)
	D3UI.bar = parent;
	HookActionButtonUpdate();
	if table.getn(slots) == 0 then
		for i = 1, 6 do
			table.insert(slots, MakeSlot(i, parent));
		end
	end

	for id = 1, 6 do
		local button = FindButton(id);
		if button and ButtonHasIcon(button) then
			PlaceButton(button, id);
			kept[id] = button;
		end
	end

	for id = 7, 12 do
		local button = FindButton(id);
		if button then
			button:ClearAllPoints();
			button:SetPoint("TOP", UIParent, "BOTTOM", 0, -600);
		end
	end
	SuppressGameBars();
	D3UI.RefreshSpells();
end

function D3UI.RefreshSpells()
	local list = SpellList();
	D3UI.spellList = list;
	for i = 1, table.getn(slots) do
		local f = slots[i];
		local s = list[i];
		f.spell = s;
		if s then
			f.icon:SetTexture(SpellIcon(s));
			f.icon:Show();
			f.rank:SetText(D3UI.db.spells.showRank and tostring(s.rank or "") or "");
		else
			f.icon:Hide();
			f.rank:SetText("");
		end
		f.cd:SetText("");

		f.coolStart, f.coolTotal = nil, nil;
	end

	local owned = 0;
	for _ in pairs(kept) do
		owned = owned + 1;
	end
	for i = 1, table.getn(slots) do
		slots[i].icon:SetAlpha(owned > 0 and 0 or 1);
	end
end

local tick = 0;
function D3UI.UpdateSpells()
	if not ShouldHide() then
		return;
	end
	tick = tick + 1;
	if tick < 6 then
		return;
	end
	tick = 0;
	SuppressGameBars();

	for _, button in pairs(kept) do
		StyleButton(button);
	end
	if not D3UI.db.spells.showCooldown then
		return;
	end

	local at = AZS_SPELLS_AT or AZS_SPELLS_UPDATED;
	local since = at and math.max(0, GetTime() - at) or 0;
	for i = 1, table.getn(slots) do
		local f = slots[i];
		local s = f.spell;
		if s then
			local cd = (tonumber(s.cd) or 0) - since;

			if f.cool then
				if cd > 0 then
					local total = tonumber(s.cdmax) or cd;
					if total < cd then
						total = cd;
					end
					local start = GetTime() - (total - cd);
					if f.coolStart ~= start or f.coolTotal ~= total then
						f.coolStart, f.coolTotal = start, total;
						SetCooldown(f.cool, start, total);
					end
				elseif f.coolStart then
					f.coolStart, f.coolTotal = nil, nil;
					ClearCooldown(f.cool);
				end
			end
			if cd >= 1 then
				f.icon:SetVertexColor(0.45, 0.45, 0.45);
				f.cd:SetText(string.format("%d", math.ceil(cd)));
			else
				f.icon:SetVertexColor(1, 1, 1);
				f.cd:SetText("");
			end
		elseif f.cool and f.coolStart then

			f.coolStart, f.coolTotal = nil, nil;
			ClearCooldown(f.cool);
		end
	end
end
