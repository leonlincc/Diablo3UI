local D3UI = _G.D3UI or {};
_G.D3UI = D3UI;

D3UI.LOCALE_TABLES = {};
D3UI.LOCALE_NAMES = {};
D3UI.LOCALE_ORDER = {};
D3UI.LOCALE = "enUS";

function D3UI.RegisterLocale(code, name, tbl)
	if type(code) ~= "string" or type(tbl) ~= "table" then
		return;
	end
	D3UI.LOCALE_TABLES[code] = tbl;
	D3UI.LOCALE_NAMES[code] = name or code;
	for _, known in ipairs(D3UI.LOCALE_ORDER) do
		if known == code then
			return;
		end
	end
	table.insert(D3UI.LOCALE_ORDER, code);
end

function D3UI.FindLocale(code)
	if type(code) ~= "string" then
		return nil;
	end
	if D3UI.LOCALE_TABLES[code] then
		return code;
	end
	local lower = string.lower(code);
	for _, known in ipairs(D3UI.LOCALE_ORDER) do
		if string.lower(known) == lower then
			return known;
		end
	end
	return nil;
end

local function DetectLocale()
	if type(AZS_LOCALE) == "string" then
		local found = D3UI.FindLocale(AZS_LOCALE);
		if found then
			return found;
		end
	end
	local raw = type(GetLocale) == "function" and GetLocale() or nil;
	if type(raw) == "string" then
		local found = D3UI.FindLocale(raw);
		if found then
			return found;
		end

		local prefix = string.sub(raw, 1, 2);
		for _, known in ipairs(D3UI.LOCALE_ORDER) do
			if string.sub(known, 1, 2) == prefix then
				return known;
			end
		end
	end
	return "enUS";
end

function D3UI.SetLocale(code)
	if code == nil or code == "auto" then
		D3UI.LOCALE = DetectLocale();
		return true;
	end
	local found = D3UI.FindLocale(code);
	if not found then
		return false;
	end
	D3UI.LOCALE = found;
	return true;
end

function D3UI.ApplyLocale()
	local db = D3UI.db;
	local want = db and db.locale or "auto";
	if want ~= "auto" and not D3UI.FindLocale(want) then
		want = "auto";
	end
	D3UI.SetLocale(want);
	return D3UI.LOCALE;
end

D3UI.L = setmetatable({}, {
	__index = function(_, key)
		local cur = D3UI.LOCALE_TABLES[D3UI.LOCALE];
		local value = cur and cur[key];
		if value == nil then
			local base = D3UI.LOCALE_TABLES.enUS;
			value = base and base[key];
		end
		if value == nil then
			value = key;
		end
		return value;
	end,
});

function D3UI.LocaleLabel(code)
	if code == nil or code == "auto" then
		return D3UI.L["Follow the game"] .. " (" .. (D3UI.LOCALE_NAMES[D3UI.LOCALE] or D3UI.LOCALE) .. ")";
	end
	return D3UI.LOCALE_NAMES[code] or tostring(code);
end

function D3UI.LocaleCodes()
	local list = { "auto" };
	for _, code in ipairs(D3UI.LOCALE_ORDER) do
		table.insert(list, code);
	end
	return table.concat(list, ", ");
end

function D3UI.LocaleList()
	local list = { "auto" };
	for _, code in ipairs(D3UI.LOCALE_ORDER) do
		table.insert(list, code);
	end
	return list;
end
