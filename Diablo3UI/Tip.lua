local D3UI = _G.D3UI;

local tipFrame, tipBody, tipMeasure;

local function ApplyTipFont(fs)
	local obj = _G["AzeriteFont11Outline"];
	if obj then
		fs:SetFontObject(obj);
		return;
	end
	if GameFontNormalSmall then
		fs:SetFontObject(GameFontNormalSmall);
		return;
	end
	if D3UI.FONT then
		pcall(function() fs:SetFont(D3UI.FONT, 11, "OUTLINE"); end);
	end
end

local function EnsureTip()
	if tipFrame then
		return tipFrame;
	end
	tipFrame = CreateFrame("Frame", "Diablo3UITip", UIParent);
	tipFrame:SetWidth(300);
	tipFrame:SetHeight(60);
	tipFrame:SetFrameStrata("TOOLTIP");
	tipFrame:SetFrameLevel(1000);
	tipFrame:EnableMouse(false);
	tipFrame:SetClampedToScreen(true);
	if tipFrame.SetBackdrop then
		tipFrame:SetBackdrop({
			bgFile = "Interface\\Buttons\\WHITE8X8",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			edgeSize = 12,
			insets = { left = 3, right = 3, top = 3, bottom = 3 },
		});
		tipFrame:SetBackdropColor(0.06, 0.06, 0.065, 1);
		tipFrame:SetBackdropBorderColor(0.62, 0.56, 0.46, 1);
	end
	tipMeasure = tipFrame:CreateFontString(nil, "OVERLAY");
	ApplyTipFont(tipMeasure);
	tipMeasure:SetText("");
	tipBody = tipFrame:CreateFontString(nil, "OVERLAY");
	ApplyTipFont(tipBody);
	tipBody:SetJustifyH("LEFT");
	tipBody:SetJustifyV("TOP");
	tipBody:SetPoint("TOPLEFT", tipFrame, "TOPLEFT", 10, -8);
	tipBody:SetPoint("TOPRIGHT", tipFrame, "TOPRIGHT", -10, -8);
	tipFrame:Hide();

	if AZS_SetOnTopOfScreens then
		pcall(AZS_SetOnTopOfScreens, "Diablo3UITip", true);
	end
	return tipFrame;
end

local function TipPlain(t)
	t = string.gsub(tostring(t or ""), "|c%x%x%x%x%x%x%x%x", "");
	t = string.gsub(t, "|r", "");
	return t;
end

local function TipMeasureWidth(t)
	if not tipMeasure then
		return 0;
	end
	pcall(function() tipMeasure:SetText(t); end);
	local ok, w = pcall(function() return tipMeasure:GetStringWidth(); end);
	pcall(function() tipMeasure:SetText(""); end);
	if ok and type(w) == "number" and w > 0 then
		return w;
	end
	return 0;
end

local function TipCharList(text)
	local t = {};
	for ch in string.gmatch(tostring(text or ""), "[\1-\127\194-\244][\128-\191]*") do
		t[#t + 1] = ch;
	end
	return t;
end

local WIDE_WORDS = { "基础值", "当前值", "Base value", "Current value" };

local function IsWideLine(line)
	if line[5] then
		return true;
	end
	local plain = TipPlain(line[1]);
	local words = { D3UI.L["Base value"], D3UI.L["Current value"] };
	for _, word in ipairs(WIDE_WORDS) do
		table.insert(words, word);
	end
	for _, word in ipairs(words) do
		if type(word) == "string" and word ~= "" and string.find(plain, word, 1, true) then
			return true;
		end
	end
	return false;
end

local function TipWidthFor(lines)
	local maxW = 0;
	for _, l in ipairs(lines or {}) do
		if IsWideLine(l) then
			local plain = TipPlain(l[1]);
			local w = TipMeasureWidth(plain);
			if w <= 0 then
				w = #TipCharList(plain) * 11;
			end
			if w > maxW then
				maxW = w;
			end
		end
	end
	if maxW <= 0 then
		return 330;
	end
	local width = maxW + 26;
	if width < 200 then
		width = 200;
	elseif width > 560 then
		width = 560;
	end
	return width;
end

local function TipWrapText(text, width)
	text = tostring(text or "");
	if text == "" or not width or width <= 40 then
		return { text };
	end
	local chars = TipCharList(text);
	if #chars <= 1 then
		return { text };
	end
	local chunks = {};
	local base = 1;
	local guard = 0;
	while base <= #chars and guard < 200 do
		guard = guard + 1;
		local widthOf = function(n)
			local piece = table.concat(chars, "", base, n);
			local w = TipMeasureWidth(piece);
			if w <= 0 then
				w = n > 0 and (#TipCharList(piece) * 11) or 0;
			end
			return w, piece;
		end;
		local restW = widthOf(#chars);
		if restW <= width then
			chunks[#chunks + 1] = table.concat(chars, "", base, #chars);
			break;
		end
		local best = 0;
		local lo, hi = base, #chars;
		while lo <= hi do
			local mid = math.floor((lo + hi) / 2);
			local w = widthOf(mid);
			if w <= width then
				best = mid;
				lo = mid + 1;
			else
				hi = mid - 1;
			end
		end
		if best < base then
			best = base;
		end
		if best >= #chars then
			chunks[#chunks + 1] = table.concat(chars, "", base, #chars);
			break;
		end
		local cut = best;
		for k = best, math.max(base, best - 8), -1 do
			if chars[k] == " " then
				cut = k - 1;
				break;
			end
		end
		if cut < base then
			cut = best;
		end
		chunks[#chunks + 1] = table.concat(chars, "", base, cut);
		base = cut + 1;
		while base <= #chars and chars[base] == " " do
			base = base + 1;
		end
	end
	if #chunks == 0 then
		chunks[1] = text;
	end
	return chunks;
end

function D3UI.TipShow(owner, lines)
	EnsureTip();
	local width = TipWidthFor(lines);
	local out = {};
	local bodyWidth = width - 20;
	for _, l in ipairs(lines or {}) do
		local text = l[1] or "";
		local r, g, b = l[2], l[3], l[4];
		local chunks = TipWrapText(text, bodyWidth);
		for _, chunk in ipairs(chunks) do
			if r then
				out[#out + 1] = string.format("|cff%02x%02x%02x%s|r",
					math.floor((r or 1) * 255), math.floor((g or 1) * 255), math.floor((b or 1) * 255), chunk);
			else
				out[#out + 1] = chunk;
			end
		end
	end
	tipBody:SetText(table.concat(out, "\n"));

	pcall(function() tipBody:SetWordWrap(true); end);
	D3UI.lastTipWidth = width;
	tipFrame:SetWidth(width);
	local h = #out * 15 + 16;
	local ok, v = pcall(function() return tipBody:GetStringHeight(); end);
	if ok and v and v > 0 then
		h = v + 16;
	end
	if h < 32 then
		h = 32;
	end
	tipFrame:SetHeight(h);

	local x, y = 0, 0;
	if GetCursorPosition then
		local okc, cx, cy = pcall(GetCursorPosition);
		if okc and cx and cy then
			local s = 1;
			if UIParent and UIParent.GetEffectiveScale then
				local ok2, sv = pcall(function() return UIParent:GetEffectiveScale(); end);
				if ok2 and sv and sv > 0 then
					s = sv;
				end
			end
			x, y = cx / s, cy / s;
		end
	end
	tipFrame:ClearAllPoints();
	local scrW = (UIParent and UIParent.GetWidth and UIParent:GetWidth()) or 1920;
	if x + width + 20 > scrW then
		tipFrame:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", x - 14, y - 18);
	else
		tipFrame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x + 14, y - 18);
	end
	tipFrame:Show();
end

function D3UI.TipHide()
	if tipFrame then
		tipFrame:Hide();
	end

	if GameTooltip and type(GameTooltip.Hide) == "function" then
		pcall(GameTooltip.Hide, GameTooltip);
	end
end

D3UI.EnsureTip = EnsureTip;
D3UI.TipPlain = TipPlain;
D3UI.TipCharList = TipCharList;
D3UI.TipWidthFor = TipWidthFor;
D3UI.TipWrapText = TipWrapText;
