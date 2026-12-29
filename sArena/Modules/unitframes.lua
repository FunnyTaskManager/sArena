local addonName, addon = ...
local module = addon:CreateModule("Unit Frames")

module.defaultSettings = {
	x = 350,
	y = 100,
	scale = 1,
	frameSpacing = 20,
	statusTextScale = 1,
	classColors = true,
	hideNames = false,
	hideBlizzardFrames = true,
}

module.optionsTable = {
	scale = {
		order = 1,
		type = "range",
		name = "Scale",
		min = 0.1,
		max = 5.0,
		step = 0.1,
		set = module.UpdateSettings,
	},
	frameSpacing = {
		order = 2,
		type = "range",
		name = "Spacing",
		min = -100,
		max = 100,
		softMin = -100,
		softMax = 100,
		step = 1,
		set = module.UpdateSettings,
	},
	hideNames = {
		order = 5,
		type = "toggle",
		name = "Hide names",
		set = module.UpdateSettings,
	},
	classColors = {
		order = 6,
		type = "toggle",
		name = "Class-colored health bars",
		width = "full",
	},
	hideBlizzardFrames = {
		order = 7,
		type = "toggle",
		name = "Hide Blizzard arena frames",
		hidden = function() return not (CompactArenaFrame or ArenaEnemyFrames) end,
		width = "full",
		set = module.UpdateSettings,
	},
}

local testClasses = { "MAGE", "ROGUE", "PRIEST", "WARRIOR", "DRUID" }

local function HideDefault(frame)
	if InCombatLockdown() or not module.db or not module.db.hideBlizzardFrames then return end
	if EditModeManagerFrame and EditModeManagerFrame:IsEditModeActive() then return end
	if frame:IsShown() then
		module.suppressed = frame
		frame:Hide()
	end
end

function addon:UpdateBlizzardFrames()
	if InCombatLockdown() or not module.db then return end
	local frame = CompactArenaFrame or ArenaEnemyFrames
	if not frame then return end
	if module.defaultFrame ~= frame then
		module.defaultFrame = frame
		if frame.UpdateVisibility then
			hooksecurefunc(frame, "UpdateVisibility", HideDefault)
		else
			frame:HookScript("OnShow", HideDefault)
		end
	end
	if module.db.hideBlizzardFrames then
		HideDefault(frame)
	elseif module.suppressed == frame then
		module.suppressed = nil
		if frame.UpdateVisibility then
			frame:UpdateVisibility()
		elseif ArenaEnemyFrames_UpdateVisible then
			ArenaEnemyFrames_UpdateVisible()
		end
	end
end

local function NewBar(parent)
	local bar = CreateFrame("StatusBar", nil, parent)
	bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
	local background = bar:CreateTexture(nil, "BACKGROUND")
	background:SetAllPoints()
	background:SetTexture("Interface\\Buttons\\WHITE8X8")
	background:SetVertexColor(0, 0, 0, 0.8)
	bar.TextString = bar:CreateFontString(nil, "OVERLAY", "TextStatusBarText")
	bar.TextString:SetPoint("CENTER")
	return bar
end

function addon:NewUnit(name, unit, index, parent)
	parent = parent or self.anchor
	local action = CreateFrame("Button", name, parent, "SecureUnitButtonTemplate")
	action:Hide()
	action.unit = unit
	action:SetAttribute("unit", unit)
	action:SetAttribute("*type1", "target")
	action:SetAttribute("*type2", "focus")
	action:RegisterForClicks("AnyUp")
	action:HookScript("OnEnter", UnitFrame_OnEnter)
	action:HookScript("OnLeave", UnitFrame_OnLeave)

	local frame = CreateFrame("Frame", nil, parent)
	frame:Hide()
	frame:SetPoint("CENTER", action)
	frame.unit, frame.index, frame.action = unit, index, action
	action.displayFrame = frame
	frame.backgroundFrame = frame:CreateTexture(nil, "BACKGROUND")
	frame.backgroundFrame:SetTexture("Interface\\Buttons\\WHITE8X8")
	frame.backgroundFrame:SetVertexColor(0, 0, 0, 0.92)
	frame.classPortrait = frame:CreateTexture(nil, "ARTWORK")
	frame.healthbar = NewBar(frame)
	frame.manabar = NewBar(frame)
	local overlay = CreateFrame("Frame", nil, frame)
	overlay:SetAllPoints()
	overlay:SetFrameLevel(frame:GetFrameLevel() + 2)
	frame.texture = overlay:CreateTexture(nil, "ARTWORK")
	frame.name = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	frame.name:SetJustifyH("LEFT")
	frame.name:SetHeight(13)
	return frame
end

function addon:CreateFrames()
	self.anchor = CreateFrame("Frame", nil, UIParent)
	self.anchor:SetSize(1, 1)
	self.anchor:SetMovable(true)
	for i = 1, self.maxEnemies do
		local frame = self:NewUnit("sArenaEnemyFrame"..i, "arena"..i, i)
		self.frames[i], self.units[frame.unit] = frame, frame
		frame.texture:SetTexture("Interface\\ArenaEnemyFrame\\UI-ArenaTargetingFrame")
		self:SetupDrag(module, frame, self.anchor, UIParent)
		self:SetupDrag(module, frame.action, self.anchor, UIParent)
		RegisterUnitWatch(frame.action)
	end
end

function module:ApplySettings()
	local anchor = addon.anchor
	anchor:ClearAllPoints()
	anchor:SetScale(self.db.scale)
	anchor:SetPoint("CENTER", UIParent, "CENTER", self.db.x, self.db.y)
	for index, frame in ipairs(addon.frames) do
		local action = frame.action
		action:ClearAllPoints()
		action:SetSize(frame:GetSize())
		if index == 1 then
			action:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", -2, 0)
		else
			action:SetPoint("TOPRIGHT", addon.frames[index - 1].action, "BOTTOMRIGHT", 0, -self.db.frameSpacing)
		end
		frame.name:SetShown(not self.db.hideNames)
	end
	addon:UpdateBlizzardFrames()
end

local function SetBar(bar, value, maximum, color)
	maximum = math.max(1, maximum or 0)
	value = math.min(value or 0, maximum)
	bar:SetMinMaxValues(0, maximum)
	bar:SetValue(value)
	bar:SetStatusBarColor(color.r, color.g, color.b)
	bar.TextString:SetText(value)
end

local healthColor = { r = 0, g = 0.8, b = 0.15 }
local powerColor = { r = 0, g = 0.3, b = 1 }

function addon:UpdateBars(frame)
	local unit = frame.unit
	local wasDead = frame.dead
	local class = module.db.classColors and frame.class and RAID_CLASS_COLORS[frame.class]
	local hp, maxHP, power, maxPower, powerType, powerToken
	if self.testMode then
		frame.dead, frame.deathPending = nil, nil
		hp, maxHP = 100 - frame.index * 5, 100
		power, maxPower = 50 + frame.index * 7, 100
	elseif frame.live and UnitExists(unit) then
		hp, maxHP = UnitHealth(unit), UnitHealthMax(unit)
		powerType, powerToken = UnitPowerType(unit)
		power, maxPower = UnitPower(unit, powerType), UnitPowerMax(unit, powerType)
		if UnitIsDeadOrGhost(unit) or (frame.dead and hp == 0 and maxHP and maxHP > 0) then
			frame.dead, frame.deathPending = true, nil
		elseif not frame.deathPending and hp and hp > 0 then
			frame.dead = nil
		end
	elseif not frame.dead then
		hp, maxHP, power, maxPower = 100, 100, 100, 100
	end
	if frame.dead then hp, power = 0, 0 end
	SetBar(frame.healthbar, hp, maxHP, class or healthColor)
	SetBar(frame.manabar, power, maxPower, PowerBarColor[powerToken] or PowerBarColor[powerType] or powerColor)
	if frame.dead then
		frame.healthbar.TextString:SetText(DEAD)
		frame.manabar.TextString:SetText("")
	elseif not self.testMode and not frame.live then
		frame.healthbar.TextString:SetText("")
		frame.manabar.TextString:SetText("")
	end
	return wasDead ~= frame.dead
end

function addon:UpdateUnitStatus(frame, exists, status, reset)
	if reset or status == "cleared" then
		frame.dead, frame.deathPending, frame.unseen, frame.cleared = nil, nil, nil, nil
	end
	if status == "cleared" then
		frame.cleared = true
	elseif status == "destroyed" and not frame.cleared then
		frame.dead, frame.deathPending, frame.unseen = true, true, nil
	elseif status == "seen" then
		frame.deathPending, frame.unseen, frame.cleared = nil, nil, nil
	elseif status == "unseen" and not frame.cleared then
		frame.unseen = true
	end
	local live = exists and not frame.unseen and not frame.cleared
	if live and not frame.live and status ~= "destroyed" then frame.deathPending = nil end
	frame.live = live
end

function addon:RefreshArena(reset, changedUnit, status)
	local _, kind = IsInInstance()
	local arena = C_PvP.IsMatchConsideredArena()
	local complete = arena and C_PvP.IsMatchComplete()
	local active = not not (kind == "arena" or (arena and (C_PvP.IsMatchActive() or complete)))
	local state = active and arena and C_PvP.GetActiveMatchState and C_PvP.GetActiveMatchState()
	local engaged = Enum and Enum.PvPMatchState and Enum.PvPMatchState.Engaged
	local preparing = state and engaged and state ~= engaged and not complete
	if (preparing and not self.preparing) or (self.matchComplete and not complete) then reset = true end
	self.preparing, self.matchComplete = preparing, complete
	if self.inArena ~= active then
		self:SetArenaActive(active)
		reset = true
	end
	if active then self.testMode = false end

	local specs = active and GetNumArenaOpponentSpecs() or 0
	local available = active and not preparing
	local count = math.max(specs, available and GetNumArenaOpponents() or 0)
	for i, frame in ipairs(self.frames) do
		local unit = frame.unit
		local exists = available and UnitExists(unit)
		local guid = available and UnitGUID(unit) or nil
		local event = available and changedUnit == unit and status or nil
		local changed = reset or event == "cleared" or (guid and frame.guid and guid ~= frame.guid)
		if changed then
			frame.guid, frame.class, frame.lastName = nil, nil, nil
			self:ResetCooldowns(frame)
		end
		local wasLive = frame.live
		self:UpdateUnitStatus(frame, exists, event, changed)
		local visible = self.testMode or (active and not frame.cleared and (i <= count or exists or guid or frame.guid or frame.dead))
		if visible then
			local specName, specIcon, specClass
			if self.testMode then
				frame.class, frame.lastName = testClasses[i], unit
			else
				if i <= specs then
					local spec = GetArenaOpponentSpec(i)
					if spec and spec > 0 then
						local _, name, _, icon, _, _, class = GetSpecializationInfoByID(spec)
						specName, specIcon, specClass = name, icon, class
					end
				end
				if preparing then
					frame.class = specClass
				else
					frame.guid = guid or frame.guid
					frame.class = select(2, UnitClass(unit)) or frame.class or specClass
					local name = UnitName(unit)
					if name and name ~= UNKNOWNOBJECT then frame.lastName = name end
				end
			end
			frame.name:SetText(frame.lastName or specName or unit)
			frame:SetAlpha((frame.unseen or (frame.live and not UnitIsConnected(unit))) and 0.55 or 1)
			self:SetPortrait(frame, specIcon)
			self:UpdateBars(frame)
			self:UpdateRacial(frame)
			if frame.live and (not wasLive or changed) then self:SyncCooldown(frame) end
		end
		frame:EnableMouse(self.testMode)
		frame:SetShown(not not visible)
		self:UpdatePet(frame, available and changedUnit == frame.petFrame.unit and status or nil, changed)
		self:UpdateCastBar(frame)
		if self.testMode and reset then self:TestCooldowns(frame) end
	end
end
