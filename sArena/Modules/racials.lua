local addonName, addon = ...
local module = addon:CreateModule("Racials")

local activeSpells = {
	[371788] = 375001, [371789] = 375029, [371790] = 375040, [371791] = 375020,
	[371792] = 375016, [371793] = 375010, [371794] = 375019, [371795] = 374997,
	[371796] = 375015, [371797] = 375033, [371798] = 374999, [371799] = 375006,
	[371800] = 375018, [371801] = 374988, [371802] = 375035, [371803] = 375024,
	[371804] = 374992, [371805] = 374994, [371806] = 374996, [371807] = 375026,
	[371808] = 375038, [371809] = 375022, [371810] = 375013, [150842] = 150828,
}

if C_ZodiacSign and C_ZodiacSign.GetZodiacSignSpells and ZODIAC_DEBUFFS then
	for aura, race in pairs(ZODIAC_DEBUFFS) do
		local spells = C_ZodiacSign.GetZodiacSignSpells(race)
		if spells and type(spells[1]) == "number" then activeSpells[aura] = spells[1] end
	end
end

local bySpell = {}
local byAura = {}
for aura, spell in pairs(activeSpells) do
	local data = { id = spell, aura = aura, cd = 120 }
	byAura[aura] = data
	bySpell[spell] = data
end
addon.constellations2Spells = byAura
addon.racialSpells = bySpell

module.defaultSettings = {
	x = -74,
	y = -19,
	size = 18,
	hideCountdownNumbers = false,
}

module.optionsTable = {
	size = {
		order = 1,
		type = "range",
		name = "Size",
		min = 10,
		max = 128,
		step = 1,
		bigStep = 2,
		set = module.UpdateSettings,
	},
	hideCountdownNumbers = {
		order = 2,
		type = "toggle",
		name = "Hide countdown numbers",
		set = module.UpdateSettings,
	},
}

local testAuras = { 371796, 371804, 150842, 371798, 371803 }

function addon.detectConstellation(unit)
	for i = 1, 40 do
		local name, _, _, _, _, _, _, _, _, _, id = UnitAura(unit, i, "HARMFUL")
		if not name then return end
		if byAura[id] then return byAura[id] end
	end
end

function addon:UpdateRacial(frame, data)
	if self.testMode then
		data = byAura[testAuras[frame.index]]
	elseif not data and (frame.live or frame.guid) then
		data = self.detectConstellation(frame.unit)
	end
	if data then
		frame.constellation = data
		data.icon = data.icon or select(3, GetSpellInfo(data.id))
		frame.racial.Icon:SetTexture(data.icon or QUESTION_MARK_ICON)
	end
end

function module:Initialize(frame)
	frame.racial = addon:NewCooldownIcon(self, frame)
end

function module:ApplySettings()
	for _, frame in ipairs(addon.frames) do
		addon:PlaceCooldownIcon(frame.racial, self.db)
	end
end
