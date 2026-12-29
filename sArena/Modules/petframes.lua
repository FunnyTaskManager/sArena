local addonName, addon = ...
local module = addon:CreateModule("Pet Frames")

module.defaultSettings = {
	x = -6,
	y = -24,
	scale = 1,
}

module.optionsTable = {
	enable = {
		order = 1,
		type = "toggle",
		name = "Enable",
		get = function() return GetCVarBool("showArenaEnemyPets") end,
		set = function(info, val)
			if InCombatLockdown() then return end
			SetCVar("showArenaEnemyPets", val and 1 or 0)
			addon:ApplySettings()
		end,
	},
	break1 = {
		order = 2,
		type = "header",
		name = "",
	},
	scale = {
		order = 3,
		type = "range",
		name = "Scale",
		min = 0.1,
		max = 5.0,
		step = 0.1,
		set = module.UpdateSettings,
	},
}

function module:Initialize(frame)
	local anchor = CreateFrame("Frame", nil, addon.anchor)
	anchor:SetMovable(true)
	anchor:SetSize(64, 15)
	local i = frame.index
	local pet = addon:NewUnit("sArenaEnemyPetFrame"..i, "arenapet"..i, i, anchor)
	pet.anchor = anchor
	pet.action:SetAllPoints(anchor)
	pet:SetSize(anchor:GetSize())
	pet.backgroundFrame:SetAllPoints()
	pet.classPortrait:SetPoint("LEFT", 1, 0)
	pet.classPortrait:SetSize(13, 13)
	pet.healthbar:SetSize(48, 7)
	pet.healthbar:SetPoint("TOPRIGHT", -1, -1)
	pet.manabar:SetSize(48, 5)
	pet.manabar:SetPoint("BOTTOMRIGHT", -1, 1)
	pet.healthbar.TextString:Hide()
	pet.manabar.TextString:Hide()
	pet.name:Hide()
	frame.petFrame = pet
	addon.units[pet.unit] = frame
	addon:SetupDrag(self, pet, anchor, frame.action)
	addon:SetupDrag(self, pet.action, anchor, frame.action)
end

function module:ApplySettings()
	self.enabled = GetCVarBool("showArenaEnemyPets")
	for _, frame in ipairs(addon.frames) do
		local pet = frame.petFrame
		pet.anchor:ClearAllPoints()
		pet.anchor:SetScale(self.db.scale)
		pet.anchor:SetPoint("CENTER", frame.action, "CENTER", self.db.x, self.db.y)
		if self.enabled and not pet.watched then
			RegisterUnitWatch(pet.action)
			pet.watched = true
		elseif not self.enabled and pet.watched then
			UnregisterUnitWatch(pet.action)
			pet.action:Hide()
			pet.watched = nil
		end
	end
end

function addon:UpdatePet(frame, status, reset)
	local pet = frame.petFrame
	local available = self.inArena and not self.preparing and not frame.cleared
	local guid = available and UnitGUID(pet.unit)
	if reset then pet.guid = nil end
	local changed = reset or (guid and pet.guid and guid ~= pet.guid)
	self:UpdateUnitStatus(pet, available and UnitExists(pet.unit), status, changed)
	pet.guid = guid or pet.guid
	if not module.enabled or not frame:IsShown() or not (self.testMode or pet.live) then
		pet:Hide()
		return
	end
	pet:EnableMouse(self.testMode)
	if self.testMode then
		pet.classPortrait:SetTexture("Interface\\Icons\\Ability_Hunter_Pet_Wolf")
	else
		SetPortraitTexture(pet.classPortrait, pet.unit)
	end
	self:UpdateBars(pet)
	pet:Show()
end
