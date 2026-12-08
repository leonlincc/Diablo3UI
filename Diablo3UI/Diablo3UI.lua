local D3UI = _G.D3UI;
local ART = D3UI.ART;

local root, bar;
local owningButtons = false;

local function BuildBar(parent)
	local w, h = D3UI.BAR_W, D3UI.BAR_H;
	local barFrame = CreateFrame("Frame", "Diablo3UIBar", parent);
	barFrame:SetWidth(w);
	barFrame:SetHeight(h);

	local top = ART.CROP_TOP / ART.TEXTURE_H;
	local bottom = (ART.CROP_BOTTOM + 1) / ART.TEXTURE_H;
	local pieces = { ART.LEFT, ART.MIDDLE, ART.RIGHT };
	local x = 0;
	for i = 1, table.getn(pieces) do
		local p = pieces[i];
		local pw = p.to - p.from + 1;
		local t = barFrame:CreateTexture(nil, "BACKGROUND");
		t:SetTexture(D3UI.MEDIA .. "bar2");
		t:SetPoint("TOPLEFT", barFrame, "TOPLEFT", x, 0);
		t:SetWidth(pw);
		t:SetHeight(h);

		t:SetTexCoord(p.from / ART.TEXTURE_W, (p.to + 1) / ART.TEXTURE_W, top, bottom);
		x = x + pw;
	end
	return barFrame;
end

local function Place()
	local a = D3UI.db.anchor;
	root:ClearAllPoints();
	root:SetPoint(a.point, UIParent, a.relPoint, a.x, a.y);
	local parent = root:GetParent();
	local ps = parent and parent.GetEffectiveScale and parent:GetEffectiveScale() or 1;
	if not ps or ps <= 0 then
		ps = 1;
	end
	root:SetScale(D3UI.db.scale / ps);
end

function D3UI.ApplyVisibility()
	if not root then
		return;
	end
	local db = D3UI.db;

	if db.enabled then
		root:Show();
	else
		root:Hide();
	end

	local ok, err = pcall(function()
		local own = db.enabled and db.hideGameHud;
		if own ~= owningButtons then
			owningButtons = own;
			if own then
				D3UI.SuppressGameBars();
			else
				D3UI.ReleaseSpellRow();
			end
		end
		D3UI.ApplyGameHud();
	end);
	if not ok and DEFAULT_CHAT_FRAME then
		DEFAULT_CHAT_FRAME:AddMessage("|cffff3333Diablo3UI|r "
			.. string.format(D3UI.L["Game bar suppression failed: %s"], tostring(err)));
	end
end

local function Step(label, fn, ...)
	local ok, err = pcall(fn, ...);
	if not ok and DEFAULT_CHAT_FRAME then
		DEFAULT_CHAT_FRAME:AddMessage("|cffff3333Diablo3UI|r "
			.. string.format(D3UI.L["%s failed: %s"], label, tostring(err)));
	end
	return ok;
end

local function Build()
	root = CreateFrame("Frame", "Diablo3UIRoot", UIParent);
	root:SetWidth(D3UI.BAR_W);
	root:SetHeight(D3UI.BAR_H);
	root:SetFrameStrata("MEDIUM");

	root:EnableMouse(false);

	if AZS_SetOnTopOfScreens then
		Step("on-top", AZS_SetOnTopOfScreens, "Diablo3UIRoot", true);
	end

	bar = BuildBar(root);
	bar:SetPoint("BOTTOM", root, "BOTTOM", 0, 0);
	D3UI.barFrame = bar;

	Step("xp bar", D3UI.CreateXpBar, root, bar);
	Step("orbs", D3UI.CreateOrbs, root);

	Step("buffs", D3UI.CreateBuffs, root);
	Step("spell row", D3UI.CreateSpellRow, bar);
	Step("gear row", D3UI.CreateGearRow, bar);

	Step("place", Place);
	Step("visibility", D3UI.ApplyVisibility);
	Step("gear refresh", D3UI.RefreshGear);

	Step("results button", D3UI.PlaceResultsButton);

	Step("target frame", D3UI.CreateTargetFrame);
end

local function OnUpdate(self, dt)

	D3UI.UpdateResults(dt);
	if not D3UI.db.enabled then
		return;
	end
	D3UI.UpdateOrbs(dt);
	D3UI.UpdateXp(dt);
	D3UI.UpdateBuffs(dt);
	D3UI.UpdateSpells();
	D3UI.UpdateGear();
	D3UI.UpdateTargetFrame(dt);

	D3UI.SuppressPlayerFrames();
	D3UI.SuppressTargetFrames();
end

local function ReapplyHud()
	D3UI.ApplyGameHud();
end

local function Wire()

	D3UI.On("AZSSPELLS", function()
		D3UI.RefreshSpells();
	end);
	D3UI.On("AZSGEAR", function()
		D3UI.RefreshGear();
	end);
	D3UI.On("AZSRUN", function()
		ReapplyHud();
		D3UI.RefreshXp();
	end);
	D3UI.On("AZSZONE", function()

		local zone = AZS_ZONE or {};
		if zone.run ~= D3UI.lastRun then
			D3UI.lastRun = zone.run;
			D3UI.ResetShieldPeak();
		end
	end);
	D3UI.On("AZSEND", function()
		D3UI.ResetShieldPeak();
	end);
	D3UI.On("AZSDASH", function()
		ReapplyHud();
	end);
	D3UI.On("AZSCARDS", function()
		ReapplyHud();
	end);

	local events = CreateFrame("Frame");
	events:RegisterEvent("PLAYER_ENTERING_WORLD");
	events:RegisterEvent("PLAYER_LOGOUT");
	events:SetScript("OnEvent", function(self, event)
		if event == "PLAYER_ENTERING_WORLD" then
			D3UI.ResetShieldPeak();
			D3UI.RefreshSpells();
			D3UI.RefreshGear();
			D3UI.RefreshXp();
			ReapplyHud();
			D3UI.PlaceResultsButton();
			D3UI.PlaceTargetFrame();
		end
	end);
end

local started = false;
local function Start()
	if started then
		return true;
	end
	if not (AZS and AZS.On) then
		return false;
	end
	started = true;
	D3UI.InitDB();

	D3UI.ApplyLocale();
	Build();
	Wire();
	root:SetScript("OnUpdate", OnUpdate);
	return true;
end

local loader = CreateFrame("Frame");
loader:RegisterEvent("ADDON_LOADED");
loader:RegisterEvent("PLAYER_ENTERING_WORLD");
loader:SetScript("OnEvent", function(self, event, name)
	if event == "ADDON_LOADED" and name ~= "Diablo3UI" then
		return;
	end

	local ok, err = pcall(Start);
	if not ok then
		started = false;
		if DEFAULT_CHAT_FRAME then
			DEFAULT_CHAT_FRAME:AddMessage("|cffff3333Diablo3UI|r "
				.. string.format(D3UI.L["Diablo3UI failed to start: %s"], tostring(err)));
		end
		return;
	end
	if started then
		self:UnregisterEvent("ADDON_LOADED");
		self:UnregisterEvent("PLAYER_ENTERING_WORLD");
	end
end);

local function Say(msg)
	DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99Diablo3UI|r " .. msg);
end

SLASH_DIABLO3UI1 = "/d3ui";
SlashCmdList["DIABLO3UI"] = function(arg)
	arg = string.lower(arg or "");

	if not D3UI.db or not root then
		if not started then
			Start();
		end
		if not D3UI.db or not root then
			Say(D3UI.L["Diablo3UI is not running: AzerothSurvivors / AzerothSurvivorsAPI are missing or disabled."]);
			return;
		end
	end
	if arg == "show" then
		D3UI.db.enabled = true;
		D3UI.ApplyVisibility();
		Say(D3UI.L["HUD shown."]);
	elseif arg == "lang" or string.sub(arg, 1, 5) == "lang " then
		local code = string.gsub(string.sub(arg, 5), "^%s*(.-)%s*$", "%1");
		if code == "" then
			Say(string.format(D3UI.L["Language: %s"], D3UI.LocaleLabel(D3UI.db.locale or "auto")));
			Say(string.format(D3UI.L["Available languages: %s"], D3UI.LocaleCodes()));
		elseif code == "auto" or D3UI.FindLocale(code) then
			D3UI.db.locale = code;
			D3UI.ApplyLocale();
			if D3UI.RebuildConfig then
				D3UI.RebuildConfig();
			end
			Say(string.format(D3UI.L["Language set to %s. Type /reload to apply it everywhere."],
				D3UI.LocaleLabel(D3UI.db.locale)));
		else
			Say(string.format(D3UI.L["Unknown language: %s"], code));
			Say(string.format(D3UI.L["Available languages: %s"], D3UI.LocaleCodes()));
		end
	else
		Say(D3UI.L["Unknown command. Try: /d3ui show | /d3ui lang [auto|code]"]);
	end
end
