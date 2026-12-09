-- Traducción de llaves a texto según el idioma.
local Strings = require(script.Parent.Config.Strings)

local Localization = {}

function Localization.resolveLanguage(localeId: string?): string
	if localeId then
		local prefix = string.lower(string.sub(localeId, 1, 2))
		local lang = Strings.Languages[prefix]
		if lang and Strings[lang] then
			return lang
		end
	end
	return Strings.Default
end

function Localization.get(lang: string, key: string, args: { [string]: any }?): string
	local tbl = Strings[lang] or Strings[Strings.Default]
	local text = tbl[key] or Strings[Strings.Default][key] or key
	if args then
		text = string.gsub(text, "{(%w+)}", function(name)
			local value = args[name]
			if value == nil then
				return "{" .. name .. "}"
			end
			return tostring(value)
		end)
	end
	return text
end

function Localization.languages(): { string }
	local list = {}
	for _, lang in Strings.Languages do
		if not table.find(list, lang) then
			table.insert(list, lang)
		end
	end
	table.sort(list)
	return list
end

return Localization
