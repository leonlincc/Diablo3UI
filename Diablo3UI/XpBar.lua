local D3UI = _G.D3UI;

local WHITE = "Interface\\Buttons\\WHITE8X8";

function D3UI.CreateXpBar(parent, bar)
	local cfg = D3UI.db.xp;
	local f = CreateFrame("Frame", "Diablo3UIXpBar", parent);
	f:SetWidth(cfg.width);
	f:SetHeight(cfg.height);
	f:SetFrameLevel(bar:GetFrameLevel());
	f:EnableMouse(false);

	local edge = f:CreateTexture(nil, "BACKGROUND");
	edge:SetAllPoints(f);
	edge:SetTexture(WHITE);
	edge:SetVertexColor(0.34, 0.30, 0.23, 1);

	local bg = f:CreateTexture(nil, "BACKGROUND");
	bg:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1);
	bg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1);
	bg:SetTexture(WHITE);
	bg:SetVertexColor(0.03, 0.03, 0.04, 0.96);

	local fill = f:CreateTexture(nil, "ARTWORK");
	fill:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1);
	fill:SetHeight(math.max(1, cfg.height - 2));
	fill:SetWidth(1);
	fill:SetTexture(WHITE);
	f.fill = fill;

	f.text = D3UI.MakeText(f, cfg.textSize, 1, 1, 1);
	f.text:SetPoint("CENTER", f, "CENTER", 0, 0);

	f.shown = 0;
	D3UI.xpBar = f;
	D3UI.xpTarget = 0;
	D3UI.xpLevel = 1;
	D3UI.ApplyXpStyle();
	return f;
end

function D3UI.ApplyXpStyle()
	local f = D3UI.xpBar;
	if not f then
		return;
	end
	local cfg = D3UI.db.xp;
	local bar = D3UI.barFrame or D3UI.bar;
	if not bar then
		return;
	end
	f:SetWidth(cfg.width);
	f:SetHeight(cfg.height);
	f:ClearAllPoints();

	f:SetPoint("TOP", bar, "TOP", cfg.offsetX or 0, cfg.offsetY or 0);
	f.fill:SetHeight(math.max(1, cfg.height - 2));
	f.fill:SetVertexColor(cfg.color[1], cfg.color[2], cfg.color[3]);
	if D3UI.FONT then
		f.text:SetFont(D3UI.FONT, cfg.textSize, "");
	end
	if cfg.show and D3UI.db.enabled then
		f:Show();
	else
		f:Hide();
	end
	D3UI.RefreshXp();
end

function D3UI.RefreshXp()
	local f = D3UI.xpBar;
	if not f then
		return;
	end
	local run = AZS_RUN or {};
	local xp, xpn, lvl = tonumber(run.xp), tonumber(run.xpn), tonumber(run.lvl);
	if not xp or not xpn or xpn <= 0 then

		if UnitXP and UnitXPMax then
			xp = tonumber(UnitXP("player"));
			xpn = tonumber(UnitXPMax("player"));
		end
	end
	local share = (xp and xpn and xpn > 0) and math.max(0, math.min(1, xp / xpn)) or 0;
	D3UI.xpTarget = share;
	if lvl then
		D3UI.xpLevel = lvl;
	end
	if D3UI.db.xp.showText then

		f.text:SetText(string.format(D3UI.L["Lv %d   %d%%"], D3UI.xpLevel or 1, math.floor(share * 100 + 0.5)));
	else
		f.text:SetText("");
	end
end

function D3UI.UpdateXp(dt)
	local f = D3UI.xpBar;
	if not f or not f:IsShown() then
		return;
	end
	local target = D3UI.xpTarget or 0;
	local cur = f.shown or 0;
	local next = cur + (target - cur) * math.min(1, dt * 10);
	if math.abs(target - next) < 0.002 then
		next = target;
	end
	f.shown = next;
	f.fill:SetWidth(math.max(1, (f:GetWidth() - 2) * next));
end
