local D3UI = _G.D3UI;

local function WantedTexts()
	local set = {};
	if type(AZS_L) == "table" then
		local t = AZS_L["Show results"];
		if type(t) == "string" and t ~= "" then
			set[t] = true;
		end
	end
	local own = D3UI.L["Show results"];
	if type(own) == "string" and own ~= "" then
		set[own] = true;
	end
	set["查看结算"] = true;
	set["Show results"] = true;
	return set;
end

local function ButtonText(f)
	if f.GetText then
		local t = f:GetText();
		if type(t) == "string" and t ~= "" then
			return t;
		end
	end
	if f.GetRegions then
		local regions = { f:GetRegions() };
		for i = 1, table.getn(regions) do
			local r = regions[i];
			if r.GetObjectType and r:GetObjectType() == "FontString" and r.GetText then
				local t = r:GetText();
				if type(t) == "string" and t ~= "" then
					return t;
				end
			end
		end
	end
	return nil;
end

local function Scan(parent, depth, want)
	if not parent or not parent.GetChildren then
		return nil;
	end
	local kids = { parent:GetChildren() };
	for i = 1, table.getn(kids) do
		local f = kids[i];
		if f.GetObjectType and f:GetObjectType() == "Button" then
			local t = ButtonText(f);
			if t and want[t] then
				return f;
			end
		end
		if depth > 0 then
			local hit = Scan(f, depth - 1, want);
			if hit then
				return hit;
			end
		end
	end
	return nil;
end

function D3UI.FindResultsButton(force)
	local b = D3UI.resultsButton;
	if b and not force then
		return b;
	end
	if not UIParent then
		return nil;
	end
	b = Scan(UIParent, 2, WantedTexts());
	D3UI.resultsButton = b;
	return b;
end

function D3UI.PlaceResultsButton()
	local cfg = (D3UI.db and D3UI.db.results) or {};
	local b = D3UI.FindResultsButton();
	if not b then
		return false;
	end
	local parent = b:GetParent();
	if cfg.move == false then
		if parent then
			b:ClearAllPoints();
			b:SetPoint("RIGHT", parent, "RIGHT", -8, 0);
		end
		b:SetFrameStrata("MEDIUM");
		D3UI.resultsAppliedScale = nil;
		return true;
	end

	local frac = tonumber(cfg.height) or 0.1944;
	local uiEff = (UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1;
	local eff = (b.GetEffectiveScale and b:GetEffectiveScale()) or uiEff;
	if not uiEff or uiEff <= 0 then
		uiEff = 1;
	end
	if not eff or eff <= 0 then
		eff = uiEff;
	end

	local k = eff / uiEff;
	b:ClearAllPoints();
	b:SetPoint("CENTER", UIParent, "BOTTOM", 0, UIParent:GetHeight() * frac / k);
	b:SetFrameStrata(cfg.strata or "DIALOG");
	D3UI.resultsAppliedScale = eff;
	return true;
end

function D3UI.ApplyResultsStyle()
	D3UI.PlaceResultsButton();
end

local elapsed = 0;
local misses = 0;
function D3UI.UpdateResults(dt)
	elapsed = elapsed + (dt or 0);
	if elapsed < 1 then
		return;
	end
	elapsed = 0;
	local b = D3UI.resultsButton;
	if not b then
		if misses < 10 then
			misses = misses + 1;
			D3UI.FindResultsButton(true);
			D3UI.PlaceResultsButton();
		end
		return;
	end
	misses = 0;
	local eff = (b.GetEffectiveScale and b:GetEffectiveScale()) or 0;
	if eff > 0 and eff ~= D3UI.resultsAppliedScale then
		D3UI.PlaceResultsButton();
	end
end
