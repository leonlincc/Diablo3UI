local D3UI = _G.D3UI;
local ART = D3UI.ART;

local BAR_SLOTS = math.floor((ART.MIDDLE.to - ART.MIDDLE.from + 1) / ART.SLOT_PITCH);

local function SlotEdge(side)
	if side == "left" then
		return D3UI.BAR_W / 2 - ART.SLOT_X0;
	end
	local lastRight = ART.SLOT_X0 + (BAR_SLOTS - 1) * ART.SLOT_PITCH + ART.SLOT_W - 1;
	return lastRight - D3UI.BAR_W / 2;
end

function D3UI.OrbReach(side)
	local cfg = D3UI.db.orb;
	local gap = tonumber(cfg.slotGap) or 0;
	return SlotEdge(side) + gap + cfg.size / 2;
end

local function CreateGalaxy(parent, size, offsetX, offsetY, dur, tex)
	local holder = CreateFrame("Frame", nil, parent);
	holder:SetWidth(size);
	holder:SetHeight(size);
	holder:SetPoint("CENTER", parent, "CENTER", offsetX, offsetY);
	holder:SetFrameLevel(3);
	local t = holder:CreateTexture(nil, "ARTWORK");
	t:SetAllPoints(holder);
	t:SetTexture(D3UI.MEDIA .. tex);
	t:SetBlendMode("ADD");
	holder.texture = t;
	local group = holder:CreateAnimationGroup();
	local spin = group:CreateAnimation("Rotation");
	spin:SetDegrees(360);
	spin:SetDuration(dur);
	group:Play();
	group:SetLooping("REPEAT");
	holder.group = group;
	return holder;
end

local DECOR_TEXTURE = { left = "d3_demon2", right = "d3_angel2" };

local function LayoutDecor(orb, side)
	local decor = orb.decor;
	if not decor then
		return;
	end
	local dcfg = D3UI.db.decor or {};
	local ratio = tonumber(dcfg.widthRatio) or 2.13;
	local w = D3UI.db.orb.size * ratio;
	local push = (type(dcfg.push) == "table" and tonumber(dcfg.push[side])) or 5;
	local lift = tonumber(dcfg.lift) or 0;
	local dir = (side == "left") and -1 or 1;

	decor:SetWidth(w);
	decor:SetHeight(w / 2);
	decor:ClearAllPoints();
	decor:SetPoint("BOTTOM", orb, "BOTTOM", dir * push, lift);

	local ocfg = D3UI.db.orb[side];
	local hidden = (dcfg.show == false) or (ocfg and ocfg.source == "none");
	if hidden then
		decor:Hide();
	else
		decor:Show();
	end
end

local function CreateDecor(orb, side)
	local decor = CreateFrame("Frame", "Diablo3UIDecor" .. side, orb);

	decor:SetFrameStrata("HIGH");
	decor:EnableMouse(false);
	local t = decor:CreateTexture(nil, "BACKGROUND");
	t:SetTexture(D3UI.MEDIA .. DECOR_TEXTURE[side]);
	t:SetAllPoints(decor);
	decor.texture = t;
	orb.decor = decor;
	LayoutDecor(orb, side);
	return decor;
end

local function CreateOrb(name, parent, side)
	local cfg = D3UI.db.orb;
	local size = cfg.size;
	local orb = CreateFrame("Frame", name, parent);
	orb:SetWidth(size);
	orb:SetHeight(size);
	orb.side = side;
	orb.bg = orb:CreateTexture(nil, "BACKGROUND");
	orb.bg:SetTexture(D3UI.MEDIA .. "orb_back2");
	orb.bg:SetAllPoints(orb);

	orb.fill = orb:CreateTexture(nil, "ARTWORK");
	orb.fill:SetTexture(D3UI.MEDIA .. "orb_filling1");
	orb.fill:SetPoint("BOTTOMLEFT", orb, "BOTTOMLEFT", 0, 0);
	orb.fill:SetWidth(size);
	orb.fill:SetHeight(size);

	orb.galaxies = {
		CreateGalaxy(orb, size - 10, 0, -5, cfg.galaxySpin[1], "galaxy2"),
		CreateGalaxy(orb, size - 10, 5, -10, cfg.galaxySpin[2], "galaxy"),
		CreateGalaxy(orb, size, -5, -15, cfg.galaxySpin[3], "galaxy3"),
	};

	orb.low = orb:CreateTexture(nil, "ARTWORK");
	orb.low:SetTexture(D3UI.MEDIA .. "orb_lowhp_glow");
	orb.low:SetAllPoints(orb);
	orb.low:SetBlendMode("BLEND");
	orb.low:SetVertexColor(1, 0, 0, 1);
	orb.low:Hide();

	orb.gloss = orb:CreateTexture(nil, "OVERLAY");
	orb.gloss:SetTexture(D3UI.MEDIA .. "orb_gloss");
	orb.gloss:SetAllPoints(orb);

	orb.value = D3UI.MakeText(orb, D3UI.db.text.size, 1, 1, 1);
	orb.value:SetPoint("CENTER", orb, "CENTER", 0, 0);

	orb:EnableMouse(true);
	orb:SetScript("OnEnter", function(self)
		D3UI.ShowOrbTip(self);
	end);
	orb:SetScript("OnLeave", function()
		GameTooltip:Hide();
	end);

	orb.ratio = 0;
	return orb;
end

local function Group(n)
	local s = tostring(math.floor((tonumber(n) or 0) + 0.5));
	local out = "";
	while string.len(s) > 3 do
		out = "," .. string.sub(s, -3) .. out;
		s = string.sub(s, 1, -4);
	end
	return s .. out;
end

function D3UI.ShowOrbTip(orb)
	local c = D3UI.db and D3UI.db.orb and D3UI.db.orb[orb.side];
	if not c or c.source == "none" then
		return;
	end
	local d = D3UI.orbData or {};
	GameTooltip:SetOwner(orb, "ANCHOR_TOP");
	if c.source == "health" then
		local hp, hpMax = d.hp or 0, d.hpMax or 0;
		GameTooltip:SetText(D3UI.L["Health"], 1, 0.82, 0);
		GameTooltip:AddLine(string.format("%s / %s", Group(hp), Group(hpMax)), 1, 1, 1);
		GameTooltip:AddLine(string.format("%d%%", hpMax > 0 and math.floor(hp / hpMax * 100 + 0.5) or 0), 0.6, 0.6, 0.6);
	elseif c.source == "shield" then
		local sh, cap = d.sh or 0, d.cap or 0;
		GameTooltip:SetText(D3UI.L["Shield"], 1, 0.82, 0);
		GameTooltip:AddLine(string.format(D3UI.L["%s now"], Group(sh)), 1, 1, 1);
		local capText = string.format(D3UI.L["Cap %s"], Group(cap));
		if D3UI.db.shield.dynamicCap then
			capText = capText .. D3UI.L[" (highest this run)"];
		end
		GameTooltip:AddLine(capText, 0.6, 0.6, 0.6);
	end
	GameTooltip:Show();
end

function D3UI.ApplyOrbStyle()
	local orbs = D3UI.orbs;
	if not orbs then
		return;
	end
	D3UI.PlaceOrbs();
	for _, side in ipairs({ "left", "right" }) do
		local orb = orbs[side];
		local c = D3UI.db.orb[side];
		if orb and c then
			orb.fill:SetVertexColor(c.fill[1], c.fill[2], c.fill[3]);
			for i = 1, table.getn(orb.galaxies) do
				local g = c.galaxy;
				orb.galaxies[i].texture:SetVertexColor(g[1], g[2], g[3]);
			end
			if c.source == "none" then
				orb:Hide();
			else
				orb:Show();
			end

			LayoutDecor(orb, side);
		end
	end
end

function D3UI.CreateOrbs(parent)
	local left = CreateOrb("Diablo3UIOrbLeft", parent, "left");
	local right = CreateOrb("Diablo3UIOrbRight", parent, "right");

	D3UI.orbs = { left = left, right = right };
	D3UI.PlaceOrbs();

	for _, side in ipairs({ "left", "right" }) do
		local orb = D3UI.orbs[side];
		local ok, err = pcall(CreateDecor, orb, side);
		if not ok and DEFAULT_CHAT_FRAME then
			DEFAULT_CHAT_FRAME:AddMessage("|cffff3333Diablo3UI|r "
				.. string.format(D3UI.L["Decoration %s failed: %s"], side, tostring(err)));
		end
	end

	D3UI.shieldPeak = 0;
	D3UI.ApplyOrbStyle();
	return left, right;
end

function D3UI.PlaceOrbs()
	local orbs = D3UI.orbs;
	if not orbs then
		return;
	end
	local cfg = D3UI.db.orb;
	for _, side in ipairs({ "left", "right" }) do
		local orb = orbs[side];
		local parent = orb and orb:GetParent();
		if orb and parent then
			local dir = (side == "left") and -1 or 1;
			orb:ClearAllPoints();
			orb:SetPoint("CENTER", parent, "BOTTOM", dir * D3UI.OrbReach(side), cfg.centerY);
		end
	end
end

function D3UI.ResetShieldPeak()
	D3UI.shieldPeak = 0;
end

local function Paint(orb, ratio)
	ratio = math.max(0, math.min(1, ratio or 0));
	orb.ratio = ratio;
	orb.fill:SetHeight(ratio * D3UI.db.orb.size);
	orb.fill:SetTexCoord(0, 1, math.abs(ratio - 1), 1);

	local alpha = ratio * (D3UI.db.orb.galaxyAlpha or 0.5);
	for i = 1, table.getn(orb.galaxies) do
		orb.galaxies[i]:SetAlpha(alpha);
	end
end

local elapsed = 0;
function D3UI.UpdateOrbs(dt)
	elapsed = elapsed + dt;
	if elapsed < 0.05 then
		return;
	end
	local step = elapsed;
	elapsed = 0;

	local orbs = D3UI.orbs;
	if not orbs then
		return;
	end
	local cfg = D3UI.db.orb;
	local showText = D3UI.db.text.show;

	local hp, hpMax = UnitHealth("player") or 0, UnitHealthMax("player") or 0;
	local hpRatio = hpMax > 0 and hp / hpMax or 0;

	local run = AZS_RUN or {};
	local sh = tonumber(run.sh) or 0;
	local cap;
	if D3UI.db.shield.dynamicCap then
		if sh > (D3UI.shieldPeak or 0) then
			D3UI.shieldPeak = sh;
		end
		cap = math.max(D3UI.shieldPeak or 0, D3UI.db.shield.minCap);
	else
		cap = math.max(tonumber(run.hpm) or 0, D3UI.db.shield.minCap);
	end
	local shRatio = cap > 0 and sh / cap or 0;

	D3UI.orbData = { hp = hp, hpMax = hpMax, sh = sh, cap = cap };

	for _, side in ipairs({ "left", "right" }) do
		local orb = orbs[side];
		local c = cfg[side];
		if orb and c and c.source ~= "none" then
			local ratio, text, low = 0, "", false;
			if c.source == "health" then
				ratio = hpRatio;
				text = D3UI.Short(hp);
				low = hpRatio <= cfg.lowHealth and hp > 1;
			elseif c.source == "shield" then
				ratio = shRatio;
				text = sh > 0 and D3UI.Short(sh) or "";
			end

			Paint(orb, orb.ratio + (ratio - orb.ratio) * math.min(1, step * 12));
			orb.value:SetText(showText and text or "");
			if low then
				orb.low:Show();
			else
				orb.low:Hide();
			end
		end
	end
end
