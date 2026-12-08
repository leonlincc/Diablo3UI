local D3UI = _G.D3UI;

local slots = {};
local MOUNT_SLOT = 6;

local SLOT_KIND = { [1] = "ring", [2] = "ring", [3] = "trinket", [4] = "trinket", [5] = "amulet" };

local SLOT_KIND_HAS = { ring = true, trinket = true, amulet = true };

local SLOT_LABEL = { ring = "Ring", trinket = "Trinket", amulet = "Amulet" };

local STEED_ICON = "Interface\\Icons\\Ability_Mount_RidingHorse";
local DASH_ICON = "Interface\\Icons\\Ability_Rogue_Sprint";

local function ButtonIcon(name)
	local tex = _G[name];
	local path = tex and tex.GetTexture and tex:GetTexture();
	if path and path ~= "" then
		return path;
	end
	return nil;
end

local function MountIconPath()

	if AZS_ZONE and tostring(AZS_ZONE.hub) == "1" then
		return ButtonIcon("AZSMountButtonIcon") or STEED_ICON;
	end

	local fromButton = ButtonIcon("AZSDashButtonIcon");
	if fromButton then
		return fromButton;
	end

	local d = AZS_DASH;
	if d and d.k ~= "steed" then
		return DASH_ICON;
	end
	return STEED_ICON;
end

local function ItemLevel(g)
	local name = g and g.name;
	if name and BDPicker and BDPicker.ItemPicks then
		local ok, n = pcall(BDPicker.ItemPicks, name);
		if ok and tonumber(n) then
			return tonumber(n);
		end
	end
	return tonumber(g and g.amount) or 1;
end

local function RarityColor(rarity)
	local colors = AZS_GEN and AZS_GEN.rarityColor;
	return (colors and colors[tonumber(rarity) or 0]) or "ffffffff";
end

local function MakeSlot(parent, i)
	local x, y, w, h = D3UI.SlotRect(i, D3UI.ART.ROW_GEAR);
	local f = CreateFrame(i == MOUNT_SLOT and "Button" or "Frame", "Diablo3UIGear" .. i, parent);
	f:SetWidth(w);
	f:SetHeight(h);
	f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y);
	f:EnableMouse(true);

	f.icon = f:CreateTexture(nil, "ARTWORK");
	f.icon:SetAllPoints(f);
	f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92);

	f.rank = D3UI.MakeText(f, 11, 1, 0.82, 0);
	f.rank:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1);

	f.cd = D3UI.MakeText(f, 13, 1, 1, 1);
	f.cd:SetPoint("CENTER", f, "CENTER", 0, 0);

	f.gear = nil;

	if i == MOUNT_SLOT then

		f:RegisterForClicks("LeftButtonUp");
		f:SetScript("OnClick", function()
			if AZS_Dash then
				AZS_Dash();
			end
		end);
		f:SetScript("OnEnter", function(self)
			local d = AZS_DASH or {};
			GameTooltip:SetOwner(self, "ANCHOR_TOP");
			local name = (AZS_ShiftName and AZS_ShiftName()) or D3UI.L["Mount"];
			GameTooltip:SetText(name, 1, 0.82, 0);
			GameTooltip:AddLine(string.format(D3UI.L["%d of %d charges · one back every %.1f sec"],
				d.n or 0, d.m or 2, d.rc or 6), 0.6, 0.6, 0.6);
			if (d.rd or 0) > 0 then
				GameTooltip:AddLine(string.format(D3UI.L["Riding: %.1f sec left"], d.rd), 1, 0.82, 0);
			end
			GameTooltip:AddLine(D3UI.L["Click to mount."], 0.5, 0.8, 1);
			GameTooltip:Show();
		end);
	else
		f:SetScript("OnEnter", function(self)
			local g = self.gear;
			if not g then
				return;
			end
			GameTooltip:SetOwner(self, "ANCHOR_TOP");
			GameTooltip:SetText(string.format("|c%s%s|r", RarityColor(g.rarity), g.name or g.bonus or ""));
			local kind = D3UI.L[SLOT_LABEL[g.slot]] or "";

			kind = kind .. " · " .. string.format(D3UI.L["Obtained %d times"], ItemLevel(g));
			GameTooltip:AddLine(kind, 0.6, 0.6, 0.6);
			GameTooltip:AddLine(string.gsub(g.text or "", " · ", "\n"), 1, 1, 1, true);
			GameTooltip:Show();
		end);
	end
	f:SetScript("OnLeave", function()
		GameTooltip:Hide();
	end);

	return f;
end

function D3UI.CreateGearRow(parent)
	slots = {};
	for i = 1, D3UI.db.gear.slots do
		slots[i] = MakeSlot(parent, i);
	end
	D3UI.gearSlots = slots;
end

function D3UI.RefreshGear()
	if not slots[1] then
		return;
	end
	local gear = AZS_GEAR or {};

	for i = 1, MOUNT_SLOT - 1 do
		local f = slots[i];
		f.gear = nil;
		f.rank:SetText("");
		f:Hide();
	end

	for _, g in ipairs(gear) do
		local kind = g.slot;
		if SLOT_KIND_HAS[kind] then
			local target;
			for i = 1, MOUNT_SLOT - 1 do
				if SLOT_KIND[i] == kind and not slots[i].gear then
					target = i;
					break;
				end
			end
			if target then
				local f = slots[target];
				f.gear = g;
				D3UI.SetIcon(f.icon, "Interface\\Icons\\" .. ((g.icon and g.icon ~= "") and g.icon or "INV_Misc_QuestionMark"));
				f.icon:SetVertexColor(1, 1, 1);
				if D3UI.db.gear.showRank then

					f.rank:SetText(tostring(ItemLevel(g)));
				end
				f:Show();
			end
		end
	end
end

function D3UI.UpdateGear()
	local f = slots[MOUNT_SLOT];
	if not f then
		return;
	end
	local d = AZS_DASH or {};
	if d.off == 1 or not d.seen then
		f:Hide();
		return;
	end
	f:Show();

	local path = MountIconPath();
	if f.iconPath ~= path then
		f.iconPath = path;
		D3UI.SetIcon(f.icon, path);
	end
	local charges = d.n or 0;
	local most = d.m or 2;

	f.rank:SetText(string.format("%d/%d", charges, most));
	local remaining = (tonumber(d.cd) or 0) - (GetTime() - (d.at or GetTime()));
	if remaining > 0 and charges < most then
		f.icon:SetVertexColor(0.45, 0.45, 0.45);
		f.cd:SetText(string.format("%d", math.ceil(remaining)));
	elseif (d.rd or 0) > 0 then

		f.icon:SetVertexColor(1, 1, 1);
		f.cd:SetText(string.format("%.0f", d.rd));
	else
		local shade = charges == 0 and 0.45 or 1;
		f.icon:SetVertexColor(shade, shade, shade);
		f.cd:SetText("");
	end
end
