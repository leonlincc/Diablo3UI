local D3UI = _G.D3UI;

local panel, picker;
local Refresh;
local OpenPicker;
local Build;

local SOURCES = { "health", "shield", "none" };

local SOURCE_LABEL = { health = "Health", shield = "Shield", none = "Hidden" };
local buildCount = 0;

local BG = "Interface\\Buttons\\WHITE8X8";
local EDGE = "Interface\\Tooltips\\UI-Tooltip-Border";

local function Panel(frame, r, g, b, a)
	frame:SetBackdrop({
		bgFile = BG, edgeFile = EDGE, edgeSize = 10,
		insets = { left = 3, right = 3, top = 3, bottom = 3 },
	});
	frame:SetBackdropColor(r or 0.05, g or 0.055, b or 0.065, a or 0.97);
	frame:SetBackdropBorderColor(0.35, 0.35, 0.38, 1);
end

local function Label(parent, text, size, x, y, w, r, g, b)
	local fs = parent:CreateFontString(nil, "OVERLAY", size and size >= 16 and "GameFontNormalLarge" or "GameFontNormal");
	fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y);
	fs:SetWidth(w);
	fs:SetJustifyH("LEFT");
	fs:SetText(text);
	fs:SetTextColor(r or 0.85, g or 0.85, b or 0.85);
	return fs;
end

local function Button(parent, text, w, h, x, y, onClick)
	local b = CreateFrame("Button", nil, parent);
	b:SetSize(w, h);
	b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y);
	b:SetBackdrop({ bgFile = BG, edgeFile = EDGE, edgeSize = 8, insets = { left = 2, right = 2, top = 2, bottom = 2 } });
	b:SetBackdropColor(0.14, 0.15, 0.18, 1);
	b:SetBackdropBorderColor(0.4, 0.4, 0.44, 1);
	b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal");
	b.text:SetPoint("CENTER", b, "CENTER", 0, 0);
	b.text:SetText(text);
	b.text:SetTextColor(0.95, 0.95, 0.95);
	b:SetScript("OnEnter", function(self) self:SetBackdropColor(0.22, 0.24, 0.28, 1) end);
	b:SetScript("OnLeave", function(self) self:SetBackdropColor(0.14, 0.15, 0.18, 1) end);
	b:SetScript("OnClick", onClick);
	return b;
end

local function Check(parent, text, x, y, get, set)
	local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate");
	c:SetSize(24, 24);
	c:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y);
	c.label = Label(parent, text, 12, x + 28, y + 5, 300);
	c:SetScript("OnClick", function(self)
		set(not get());
		self:SetChecked(get() and true or false);
		Refresh();
	end);
	return c;
end

local function Swatch(parent, x, y, get, set)
	local b = CreateFrame("Button", nil, parent);
	b:SetSize(40, 20);
	b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y);
	b:SetBackdrop({ bgFile = BG, edgeFile = EDGE, edgeSize = 8, insets = { left = 2, right = 2, top = 2, bottom = 2 } });
	b:SetBackdropBorderColor(0.5, 0.5, 0.54, 1);
	b:SetScript("OnClick", function()
		OpenPicker(get, set);
	end);
	b.refresh = function()
		local c = get();
		b:SetBackdropColor(c[1], c[2], c[3], 1);
	end;
	return b;
end

local pickerTarget;

local function BuildPicker()
	local f = CreateFrame("Frame", "Diablo3UIColorPicker", UIParent);
	f:SetSize(250, 190);
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 0);
	f:SetFrameStrata("FULLSCREEN_DIALOG");
	f:SetFrameLevel(700);
	f:EnableMouse(true);
	f:SetMovable(true);
	f:RegisterForDrag("LeftButton");
	f:SetScript("OnDragStart", f.StartMoving);
	f:SetScript("OnDragStop", f.StopMovingOrSizing);
	Panel(f);

	Label(f, D3UI.L["Pick a color"], 13, 14, 12, 220, 1, 0.82, 0);

	local preview = CreateFrame("Frame", nil, f);
	preview:SetSize(220, 22);
	preview:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -34);
	preview:SetBackdrop({ bgFile = BG, edgeFile = EDGE, edgeSize = 8, insets = { left = 2, right = 2, top = 2, bottom = 2 } });
	f.preview = preview;

	f.sliders = {};
	for i = 1, 3 do
		local y = 66 + (i - 1) * 26;
		Label(f, ({ "R", "G", "B" })[i], 12, 14, y + 2, 16);
		local s = CreateFrame("Slider", nil, f);
		s:SetSize(160, 14);
		s:SetPoint("TOPLEFT", f, "TOPLEFT", 36, -y);
		s:SetOrientation("HORIZONTAL");
		s:SetMinMaxValues(0, 1);
		s:SetValueStep(0.01);
		s:SetBackdrop({ bgFile = BG });
		s:SetBackdropColor(0.12, 0.13, 0.15, 1);
		s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal");
		s:SetScript("OnValueChanged", function(self, v)
			if not f.live then
				return;
			end
			local c = pickerTarget.get();
			c[i] = v;
			pickerTarget.set(c);
			f.preview:SetBackdropColor(c[1], c[2], c[3], 1);
			Refresh();
		end);
		f.sliders[i] = s;
	end

	Button(f, D3UI.L["Close"], 100, 24, 14, 152, function() f:Hide() end);
	Button(f, D3UI.L["Cancel"], 100, 24, 134, 152, function()
		if f.original then
			pickerTarget.set(f.original);
			Refresh();
		end
		f:Hide();
	end);

	f:SetScript("OnHide", function()
		f.live = false;
		if AZS_SetOnTopOfScreens then
			AZS_SetOnTopOfScreens("Diablo3UIColorPicker", false);
		end
	end);
	f:Hide();
	return f;
end

local function OpenPickerNow(get, set)
	if not picker then
		picker = BuildPicker();
	end
	pickerTarget = { get = get, set = set };
	local c = get();
	picker.original = { c[1], c[2], c[3] };
	picker.live = false;
	for i = 1, 3 do
		picker.sliders[i]:SetValue(c[i]);
	end
	picker.preview:SetBackdropColor(c[1], c[2], c[3], 1);
	picker.live = true;
	picker:Show();
	if AZS_SetOnTopOfScreens then
		AZS_SetOnTopOfScreens("Diablo3UIColorPicker", true);
	end
end

OpenPicker = OpenPickerNow;

Refresh = function()
	if not panel then
		return;
	end
	D3UI.ApplyVisibility();
	D3UI.ApplyOrbStyle();
	D3UI.ApplyXpStyle();
	D3UI.ApplyBuffStyle();
	D3UI.ApplyResultsStyle();
	D3UI.ApplyTargetStyle();
	for _, sw in ipairs(panel.swatches) do
		sw.refresh();
	end
	for _, c in ipairs(panel.checks) do
		c:SetChecked(c.get() and true or false);
	end
	for _, b in ipairs(panel.sourceButtons) do
		b.text:SetText(D3UI.L[SOURCE_LABEL[b.get()]] or b.get());
	end
	if panel.langButton then
		panel.langButton.text:SetText(D3UI.LocaleLabel(D3UI.db.locale or "auto"));
	end
end

Build = function()

	local frameName = "Diablo3UIConfig";
	if buildCount > 0 then
		frameName = frameName .. buildCount;
	end
	buildCount = buildCount + 1;
	local f = CreateFrame("Frame", frameName, UIParent);
	f:SetSize(430, 706);
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 0);
	f:SetFrameStrata("FULLSCREEN_DIALOG");
	f:SetFrameLevel(600);
	f:EnableMouse(true);
	f:SetMovable(true);
	f:RegisterForDrag("LeftButton");
	f:SetScript("OnDragStart", f.StartMoving);
	f:SetScript("OnDragStop", f.StopMovingOrSizing);
	Panel(f);

	f.swatches = {};
	f.checks = {};
	f.sourceButtons = {};

	Label(f, "Diablo3UI", 18, 16, 14, 300, 1, 0.82, 0);
	Button(f, "X", 26, 24, 388, 12, function() f:Hide() end);

	local y = 52;
	for _, side in ipairs({ "left", "right" }) do
		Label(f, D3UI.L[side == "left" and "Left orb" or "Right orb"], 14, 16, y, 200, 0.6, 0.85, 1);
		y = y + 24;

		Label(f, D3UI.L["Shows"], 12, 24, y + 5, 80);
		local sb = Button(f, "", 150, 24, 110, y, function()
			local c = D3UI.db.orb[side];
			local idx = 1;
			for i = 1, table.getn(SOURCES) do
				if SOURCES[i] == c.source then
					idx = i;
				end
			end
			c.source = SOURCES[(idx % table.getn(SOURCES)) + 1];

			if D3UI.orbs and D3UI.orbs[side] then
				D3UI.orbs[side].ratio = 0;
			end
			Refresh();
		end);
		sb.get = function() return D3UI.db.orb[side].source end;
		table.insert(f.sourceButtons, sb);
		y = y + 32;

		Label(f, D3UI.L["Fill color"], 12, 24, y + 3, 120);
		table.insert(f.swatches, Swatch(f, 150, y, function() return D3UI.db.orb[side].fill end, function(c)
			D3UI.db.orb[side].fill = { c[1], c[2], c[3] };
		end));
		y = y + 28;

		Label(f, D3UI.L["Galaxy color"], 12, 24, y + 3, 120);
		table.insert(f.swatches, Swatch(f, 150, y, function() return D3UI.db.orb[side].galaxy end, function(c)
			D3UI.db.orb[side].galaxy = { c[1], c[2], c[3] };
		end));
		y = y + 36;
	end

	Label(f, D3UI.L["General"], 14, 16, y, 200, 0.6, 0.85, 1);
	y = y + 24;

	local c1 = Check(f, D3UI.L["Hide the game's own spell bar and jewelry row"], 16, y,
		function() return D3UI.db.hideGameHud end,
		function(v) D3UI.db.hideGameHud = v end);
	c1.get = function() return D3UI.db.hideGameHud end;
	table.insert(f.checks, c1);
	y = y + 26;

	local c4 = Check(f, D3UI.L["Hide the game's own player health bar (bottom left)"], 16, y,
		function() return D3UI.db.hidePlayerFrame end,
		function(v) D3UI.db.hidePlayerFrame = v end);
	c4.get = function() return D3UI.db.hidePlayerFrame end;
	table.insert(f.checks, c4);
	y = y + 26;

	local c2 = Check(f, D3UI.L["Show numbers on the orbs"], 16, y,
		function() return D3UI.db.text.show end,
		function(v) D3UI.db.text.show = v end);
	c2.get = function() return D3UI.db.text.show end;
	table.insert(f.checks, c2);
	y = y + 26;

	local c3 = Check(f, D3UI.L["Show rank on spells and amulets"], 16, y,
		function() return D3UI.db.spells.showRank end,
		function(v) D3UI.db.spells.showRank = v; D3UI.db.gear.showRank = v; D3UI.RefreshSpells(); D3UI.RefreshGear() end);
	c3.get = function() return D3UI.db.spells.showRank end;
	table.insert(f.checks, c3);
	y = y + 26;

	local c5 = Check(f, D3UI.L["Show demon / angel decorations beside the orbs"], 16, y,
		function() return D3UI.db.decor and D3UI.db.decor.show end,
		function(v) D3UI.db.decor.show = v end);
	c5.get = function() return D3UI.db.decor and D3UI.db.decor.show end;
	table.insert(f.checks, c5);
	y = y + 26;

	local c6 = Check(f, D3UI.L["Show the experience bar above the item row"], 16, y,
		function() return D3UI.db.xp and D3UI.db.xp.show end,
		function(v) D3UI.db.xp.show = v end);
	c6.get = function() return D3UI.db.xp and D3UI.db.xp.show end;
	table.insert(f.checks, c6);
	y = y + 26;

	local c7 = Check(f, D3UI.L["Move the game's 'Show results' button above the HUD"], 16, y,
		function() return D3UI.db.results and D3UI.db.results.move end,
		function(v) D3UI.db.results.move = v end);
	c7.get = function() return D3UI.db.results and D3UI.db.results.move end;
	table.insert(f.checks, c7);
	y = y + 26;

	local c8 = Check(f, D3UI.L["Show the target health bar (lower middle, centered)"], 16, y,
		function() return D3UI.db.target and D3UI.db.target.show end,
		function(v) D3UI.db.target.show = v end);
	c8.get = function() return D3UI.db.target and D3UI.db.target.show end;
	table.insert(f.checks, c8);
	y = y + 26;

	local c9 = Check(f, D3UI.L["Hide the game's own target frame (top right)"], 16, y,
		function() return D3UI.db.target and D3UI.db.target.hideNative end,
		function(v) D3UI.db.target.hideNative = v end);
	c9.get = function() return D3UI.db.target and D3UI.db.target.hideNative end;
	table.insert(f.checks, c9);
	y = y + 26;

	local c10 = Check(f, D3UI.L["Target health bar takes mouse clicks"], 16, y,
		function() return D3UI.db.target and D3UI.db.target.clickable end,
		function(v) D3UI.db.target.clickable = v end);
	c10.get = function() return D3UI.db.target and D3UI.db.target.clickable end;
	table.insert(f.checks, c10);
	y = y + 26;

	local c11 = Check(f, D3UI.L["Show buffs (left to right) and debuffs (right to left) above the experience bar"], 16, y,
		function() return D3UI.db.buffs and D3UI.db.buffs.show end,
		function(v) D3UI.db.buffs.show = v end);
	c11.get = function() return D3UI.db.buffs and D3UI.db.buffs.show end;
	table.insert(f.checks, c11);
	y = y + 30;

	Label(f, D3UI.L["Language"], 12, 24, y + 3, 120);
	local lb = Button(f, "", 190, 24, 150, y, function()
		local list = D3UI.LocaleList();
		local current = D3UI.db.locale or "auto";
		local idx = 1;
		for i = 1, table.getn(list) do
			if list[i] == current then
				idx = i;
			end
		end
		D3UI.db.locale = list[(idx % table.getn(list)) + 1];
		D3UI.ApplyLocale();
		D3UI.RebuildConfig();
	end);
	lb.text:SetText(D3UI.LocaleLabel(D3UI.db.locale or "auto"));
	f.langButton = lb;
	y = y + 34;

	Button(f, D3UI.L["Restore defaults"], 190, 26, 16, y, function()
		D3UI.ResetDB();
		D3UI.db.enabled = true;
		D3UI.ApplyLocale();
		D3UI.ApplyOrbStyle();

		D3UI.RebuildConfig();
	end);
	Button(f, D3UI.L["Close"], 190, 26, 224, y, function() f:Hide() end);

	f:SetScript("OnShow", function()
		if AZS_SetOnTopOfScreens then
			AZS_SetOnTopOfScreens(frameName, true);
		end
		Refresh();
	end);
	f:SetScript("OnHide", function()
		if AZS_SetOnTopOfScreens then
			AZS_SetOnTopOfScreens(frameName, false);
		end
		if picker then
			picker:Hide();
		end
	end);
	f:Hide();
	return f;
end

function D3UI.RebuildConfig()
	if not panel then
		return;
	end
	panel:Hide();
	if picker then
		picker:Hide();
	end
	panel:SetParent(nil);
	panel = nil;
	panel = Build();
	panel:Show();
end

function D3UI.ToggleConfig()
	if not D3UI.db then
		return;
	end
	if not panel then
		panel = Build();
	end
	if panel:IsShown() then
		panel:Hide();
	else
		panel:Show();
	end
end
