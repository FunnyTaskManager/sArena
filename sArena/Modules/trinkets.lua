local addonName, addon = ...
local module = addon:CreateModule("Trinkets")

module.defaultSettings = {
	x = -74,
	y = -3,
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

function addon:NewCooldownIcon(owner, frame)
	local icon = CreateFrame("Frame", nil, frame, "sArenaIconTemplate")
	icon.unit = frame.unit
	icon:SetFrameLevel(frame:GetFrameLevel() + 4)
	icon.cooldown:SetFrameLevel(icon:GetFrameLevel() + 1)
	self:SetupDrag(owner, icon)
	return icon
end

function addon:PlaceCooldownIcon(icon, db)
	icon:ClearAllPoints()
	icon:SetPoint("CENTER", db.x, db.y)
	icon:SetSize(db.size, db.size)
	icon.cooldown.Text:SetShown(not db.hideCountdownNumbers)
end

local function Start(icon, duration, start)
	icon.starttime = start or GetTime()
	icon.time = duration
	icon.cooldown:Show()
	icon.cooldown:SetCooldownTimes(icon.starttime, duration)
end

local function Share(icon, duration)
	if duration and icon.starttime + icon.time < GetTime() + duration then
		Start(icon, duration)
	end
end

function addon:TrackCooldown(source, spell)
	local racial = self.racialSpells[spell]
	if spell ~= 42292 and not racial then return end
	for _, frame in ipairs(self.frames) do
		if not frame.cleared and source == (UnitGUID(frame.unit) or frame.guid) then
			if racial then
				self:UpdateRacial(frame, racial)
				Start(frame.racial, racial.cd)
				Share(frame.CC, self.overallCooldown[racial.aura])
			else
				if not frame.constellation then self:UpdateRacial(frame) end
				Start(frame.CC, 120)
				if frame.constellation then
					Share(frame.racial, self.overallCooldown[frame.constellation.aura])
				end
			end
			return
		end
	end
end

function addon:SyncCooldown(frame)
	if not C_PvP.GetArenaCrowdControlInfo or not frame.live then return end
	local spell, start, duration = C_PvP.GetArenaCrowdControlInfo(frame.unit)
	if not spell or not start or not duration or duration <= 0 or start <= 0 then return end
	if start + duration <= GetTime() * 1000 then return end
	if spell == 42292 then
		Start(frame.CC, duration / 1000, start / 1000)
	elseif self.racialSpells[spell] then
		self:UpdateRacial(frame, self.racialSpells[spell])
		Start(frame.racial, duration / 1000, start / 1000)
	end
end

local function Reset(icon)
	icon.time, icon.starttime = 0, 0
	icon.cooldown:SetCooldownTimes(0, 0)
	icon.cooldown:Hide()
	icon:EnableMouse(addon.testMode)
end

function addon:ResetCooldowns(frame)
	Reset(frame.CC)
	Reset(frame.racial)
	frame.constellation = nil
	frame.racial.Icon:SetTexture(nil)
end

function addon:TestCooldowns(frame)
	Start(frame.CC, 120 - frame.index * 8)
	Start(frame.racial, 90 - frame.index * 9)
end

function module:Initialize(frame)
	frame.CC = addon:NewCooldownIcon(self, frame)
	frame.CC.Icon:SetTexture(UnitFactionGroup("player") == "Horde" and "Interface\\Icons\\inv_jewelry_trinketpvp_02" or "Interface\\Icons\\inv_jewelry_trinketpvp_01")
end

function module:ApplySettings()
	for _, frame in ipairs(addon.frames) do
		addon:PlaceCooldownIcon(frame.CC, self.db)
	end
end
