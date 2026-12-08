local D3UI = _G.D3UI;

local WHITE = "Interface\\Buttons\\WHITE8X8";

local holder;
local icons = {};
local ticked = 0;

local function TimeText(seconds)
	if seconds >= 3600 then
		return math.floor(seconds / 3600 + 0.5) .. "h";
	elseif seconds >= 60 then
		return math.floor(seconds / 60 + 0.5) .. "m";
	elseif seconds >= 10 then
		return string.format("%d", math.floor(seconds));
	end
	return string.format("%.1f", seconds);
end

local function MakeIcon(parent)
	local f = CreateFrame("Button", nil, parent);
	f:EnableMouse(true);

	local edge = f:CreateTexture(nil, "BACKGROUND");
	edge:SetTexture(WHITE);
	edge:SetPoint("TOPLEFT", f, "TOPLEFT", -1, 1);
	edge:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 1, -1);
	f.edge = edge;

	f.icon = f:CreateTexture(nil, "ARTWORK");
	f.icon:SetAllPoints(f);
	f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92);

	f.time = D3UI.MakeText(f, 10, 1, 0.95, 0.6);
	f.time:SetPoint("CENTER", f, "CENTER", 0, 0);

	f.count = D3UI.MakeText(f, 9, 1, 1, 1);
	f.count:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1);

	f.buffIndex = nil;
	f.helpful = false;

	f:RegisterForClicks("RightButtonUp");
	f:SetScript("OnClick", function(self)
		if self.helpful and self.buffIndex and CancelPlayerBuff then
			CancelPlayerBuff(self.buffIndex);
		end
	end);
	f:SetScript("OnEnter", function(self)
		if not self.buffIndex then
			return;
		end
		GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT");
		GameTooltip:SetPlayerBuff(self.buffIndex);
	end);
	f:SetScript("OnLeave", function()
		GameTooltip:Hide();
	end);

	f:Hide();
	return f;
end

function D3UI.CreateBuffs(parent)
	holder = CreateFrame("Frame", "Diablo3UIBuffs", parent);
	holder:SetWidth(1);
	holder:SetHeight(1);
	holder:EnableMouse(false);
	D3UI.buffHolder = holder;
	D3UI.ApplyBuffStyle();
	return holder;
end

function D3UI.ApplyBuffStyle()
	local cfg = D3UI.db.buffs;
	if not holder or not cfg then
		return;
	end

	local anchor = D3UI.xpBar or D3UI.barFrame;
	if anchor then
		holder:ClearAllPoints();
		holder:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", cfg.offsetX or 0, cfg.offsetY or 0);
	end
	for index = table.getn(icons) + 1, cfg.max do
		icons[index] = MakeIcon(holder);
	end
	local perRow = math.max(1, cfg.perRow or 10);
	local step = cfg.size + cfg.gap;
	for index = 1, table.getn(icons) do
		local f = icons[index];
		f:SetWidth(cfg.size);
		f:SetHeight(cfg.size);
		f:ClearAllPoints();
		if index <= perRow then

			f:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", (index - 1) * step, 0);
		else

			local k = index - perRow;
			f:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", (perRow - k) * step, step);
		end
		if index > cfg.max then
			f.buffIndex = nil;
			f:Hide();
		end
	end
	if cfg.show and D3UI.db.enabled then
		holder:Show();
	else
		holder:Hide();
	end
end

function D3UI.UpdateBuffs(dt)
	if not holder or not holder:IsShown() then
		return;
	end
	ticked = ticked + (dt or 0);
	if ticked < 0.1 then
		return;
	end
	ticked = 0;

	local cfg = D3UI.db.buffs;
	if not cfg or not GetPlayerBuff then
		return;
	end
	local perRow = math.max(1, cfg.perRow or 10);
	local used = {};
	local shown = { 0, 0 };
	for pass = 1, 2 do
		local filter = pass == 1 and "HELPFUL" or "HARMFUL";
		if pass == 1 or cfg.debuffs ~= false then
			for slot = 0, 15 do
				local index = GetPlayerBuff(slot, filter);
				if index and index >= 0 and shown[pass] < perRow then
					shown[pass] = shown[pass] + 1;
					local iconIndex = (pass == 1) and shown[pass] or (perRow + shown[pass]);
					local f = icons[iconIndex];
					if f then
						used[iconIndex] = true;
						f.buffIndex = index;
						f.helpful = (pass == 1);
						f.icon:SetTexture(GetPlayerBuffTexture(index));

						if pass == 1 then
							f.edge:SetVertexColor(0, 0, 0, 1);
						else
							f.edge:SetVertexColor(0.85, 0.10, 0.10, 1);
						end
						local left = GetPlayerBuffTimeLeft(index);
						f.time:SetText(left and left > 0 and TimeText(left) or "");
						local count = GetPlayerBuffApplications(index);
						f.count:SetText(count and count > 1 and tostring(count) or "");
						f:Show();
					end
				end
			end
		end
	end

	for index = 1, table.getn(icons) do
		if not used[index] then
			local f = icons[index];
			if f.buffIndex or f:IsShown() then
				f.buffIndex = nil;
				f:Hide();
			end
		end
	end
end
