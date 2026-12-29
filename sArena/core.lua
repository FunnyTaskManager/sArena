local addonName, addon = ...
addon.addonTitle = GetAddOnMetadata(addonName, "Title")
addon.exclamation = "|TInterface\\OptionsFrame\\UI-OptionsFrame-NewFeatureIcon:0:0:0:-1|t"

addon.testMode = false
addon.frames = {}
addon.units = {}
addon.maxEnemies = 5

addon.overallCooldown = {
	[371796] = 90,
	[371804] = 45,
}

addon.defaultSettings = {
	profile = {
		minimap = {
			hide = false,
		},
	},
}

addon.optionsTable = {
	name = addon.addonTitle,
	type = "group",
	args = {
		title = {
			order = 1,
			type = "description",
			fontSize = "large",
			image = "Interface\\AddOns\\"..addonName.."\\Media\\logo",
			imageWidth = 26,
			imageHeight = 26,
			name = addon.addonTitle .. " " .. GetAddOnMetadata(addonName, "Version"),
		},
		break1 = {
			order = 2,
			type = "header",
			name = "",
		},
		dragNotice = {
			order = 3,
			type = "description",
			fontSize = "medium",
			name = addon.exclamation .. "Ctrl+Shift+Click to move various elements",
		},
		break2 = {
			order = 4,
			type = "header",
			name = "",
		},
		test = {
			order = 5,
			type = "execute",
			name = "Test",
			func = function()
				local _, instanceType = IsInInstance()
				if InCombatLockdown() or instanceType == "arena" then
					print(addonName .. ": Must leave combat and arena to do that.")
				else
					addon:OnEvent("TEST_MODE")
				end
			end,
			--width = 0.5,
		},
		hide = {
			order = 6,
			type = "execute",
			name = "Hide",
			func = function()
				if InCombatLockdown() then
					print(addonName .. ": Must leave combat to do that.")
				elseif addon.testMode then
					addon:OnEvent("TEST_MODE")
				end
			end,
			--width = 0.5,
		},
		minimapButton = {
			order = 7,
			type = "toggle",
			name = "Minimap Button",
			get = function(info) return not addon.db.profile.minimap.hide end,
			set = function(info, val)
				addon.db.profile.minimap.hide = not val
				addon.icon:Refresh(addonName, addon.db.profile.minimap)
			end,
		},
	},
}

addon.layouts = {}

function addon:AddLayout(name, asciiName)
	self.layouts[name] = {
		asciiName = asciiName
	}

	return self.layouts[name]
end

function addon:GetLayouts()
	local _table = {}
	
	for index, value in pairs(self.layouts) do
		_table[index] = value.asciiName
	end
	
	return _table
end

addon.modules = {}

local moduleOrder = {}

function addon:CreateModule(name)
	self.modules[name] = {
		order = #moduleOrder + 1,
		UpdateSettings = function(info, val)
			if InCombatLockdown() then
				print(addonName .. ": Must leave combat to do that.")
				return
			end

			self.db.profile[name][info[#info]] = val
			self:ApplySettings()
		end
	}

	moduleOrder[#moduleOrder + 1] = self.modules[name]

	return self.modules[name]
end

function addon:ApplySettings()
	if InCombatLockdown() then
		self.pendingSettings = true
		return
	end
	self.pendingSettings = nil
	for name, module in pairs(self.modules) do
		module.db = self.db.profile[name]
	end

	if not self.anchor then
		self:CreateFrames()
		for _, module in ipairs(moduleOrder) do
			if module.Initialize then
				for _, frame in ipairs(self.frames) do
					module:Initialize(frame)
				end
			end
		end
	end

	for _, module in ipairs(moduleOrder) do
		module:ApplySettings()
	end
	self:RefreshArena()
end

local function FinishDrag()
	local drag = addon.drag
	if not drag or InCombatLockdown() then return end
	addon.drag = nil
	local target = drag.target
	target:StopMovingOrSizing()
	target:SetUserPlaced(false)
	local parentX, parentY = drag.anchor:GetCenter()
	local x, y = target:GetCenter()
	if x and parentX and drag.db == drag.module.db then
		local scale = target:GetEffectiveScale() / drag.anchor:GetEffectiveScale()
		drag.db.x = floor((x - parentX / scale) * 10 + 0.5) / 10
		drag.db.y = floor((y - parentY / scale) * 10 + 0.5) / 10
	end
	addon:ApplySettings()
end

function addon:SetupDrag(module, control, target, anchor)
	target = target or control
	control:HookScript("OnMouseDown", function(_, button)
		if button ~= "LeftButton" or self.drag or InCombatLockdown() then return end
		if not IsShiftKeyDown() or not IsControlKeyDown() then return end
		self.drag = { target = target, anchor = anchor or target:GetParent(), module = module, db = module.db }
		target:StartMoving()
	end)
	control:HookScript("OnMouseUp", function()
		if self.drag and self.drag.target == target then FinishDrag() end
	end)
end

local arenaEvents = {
	"UNIT_HEALTH", "UNIT_HEALTH_FREQUENT", "UNIT_MAXHEALTH", "UNIT_POWER", "UNIT_MAXPOWER",
	"UNIT_DISPLAYPOWER", "UNIT_NAME_UPDATE", "UNIT_CONNECTION", "UNIT_PET", "UNIT_AURA",
	"COMBAT_LOG_EVENT_UNFILTERED", "ARENA_CROWD_CONTROL_SPELL_UPDATE",
}

function addon:SetArenaActive(active)
	if self.inArena == active then return end
	self.inArena = active
	for _, event in ipairs(arenaEvents) do
		if active then
			self.eventHandler:RegisterEvent(event)
		else
			self.eventHandler:UnregisterEvent(event)
		end
	end
end

function addon:OnEvent(event, ...)
	if event == "ADDON_LOADED" then
		if ... ~= addonName then return end
		self.eventHandler:UnregisterEvent(event)

		-- Import options tables & default settings from modules into core
		for module, _ in pairs(addon.modules) do
			addon.optionsTable.args[module] = {
				order = addon.modules[module].order,
				type = "group",
				name = module,
				get = function(info) return addon.db.profile[module][info[#info]] end,
				set = addon.modules[module].UpdateSettings,
				args = addon.modules[module].optionsTable,
			}
	
			addon.defaultSettings.profile[module] = addon.modules[module].defaultSettings
		end

		addon.db = LibStub("AceDB-3.0"):New(addonName.."DB", addon.defaultSettings, true)
		addon.optionsTable.args.profile = LibStub("AceDBOptions-3.0"):GetOptionsTable(addon.db)

		LibStub("AceConfig-3.0"):RegisterOptionsTable(addonName, addon.optionsTable)
		LibStub("AceConfigDialog-3.0"):AddToBlizOptions(addonName, addon.addonTitle)
		LibStub("AceConfigDialog-3.0"):SetDefaultSize(addonName, 650, 500)

		local LDB = LibStub("LibDataBroker-1.1"):NewDataObject(addonName, {
			type = "launcher",
			icon = "Interface\\AddOns\\"..addonName.."\\Media\\logo",
			OnTooltipShow = function(tooltip) tooltip:AddLine(addon.addonTitle) end,
			OnClick = function()
				local config = LibStub("AceConfigDialog-3.0")
	
				if config.OpenFrames[addonName] then
					config:Close(addonName)
				else
					config:Open(addonName)
				end
			end,
		})

		addon.icon = LibStub("LibDBIcon-1.0")
		addon.icon:Register(addonName, LDB, addon.db.profile.minimap)

		local function OnProfileChange()
			addon.icon:Refresh(addonName, addon.db.profile.minimap)
			addon:ApplySettings()
		end

		addon.db.RegisterCallback(addon, "OnProfileChanged", OnProfileChange)
		addon.db.RegisterCallback(addon, "OnProfileCopied", OnProfileChange)
		addon.db.RegisterCallback(addon, "OnProfileReset", OnProfileChange)

		local function ChatCommand(input)
			input = strtrim(input or "")
			if input == "" then
				LibStub("AceConfigDialog-3.0"):Open(addonName)
			elseif input:lower() == "test" then
				addon.optionsTable.args.test.func()
			elseif input:lower() == "hide" then
				addon.optionsTable.args.hide.func()
			else
				LibStub("AceConfigCmd-3.0"):HandleCommand(addonName, addonName, input)
			end
		end

		LibStub("AceConsole-3.0"):RegisterChatCommand(addonName, ChatCommand)
		for _, name in ipairs({
			"PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "CVAR_UPDATE",
			"ARENA_OPPONENT_UPDATE", "ARENA_PREP_OPPONENT_SPECIALIZATIONS", "PVP_MATCH_STATE_CHANGED",
		}) do
			self.eventHandler:RegisterEvent(name)
		end
		self:ApplySettings()
	elseif event == "PLAYER_REGEN_ENABLED" then
		if self.drag then
			FinishDrag()
		elseif self.pendingSettings then
			self:ApplySettings()
		else
			self:UpdateBlizzardFrames()
		end
	elseif not self.anchor then
		return
	elseif event == "TEST_MODE" then
		if self.inArena or InCombatLockdown() then return end
		self.testMode = not self.testMode
		self:RefreshArena(true)
	elseif event == "PLAYER_REGEN_DISABLED" then
		if self.testMode then
			self.testMode = false
			self:RefreshArena(true)
		end
	elseif event == "PLAYER_ENTERING_WORLD" then
		self.testMode = false
		self:RefreshArena(true)
		self:UpdateBlizzardFrames()
	elseif event == "CVAR_UPDATE" then
		local key = ...
		if key == "SHOW_ARENA_ENEMY_PETS_TEXT" or key == "showArenaEnemyPets" then
			self:ApplySettings()
		end
	elseif event == "ARENA_PREP_OPPONENT_SPECIALIZATIONS" or event == "PVP_MATCH_STATE_CHANGED" then
		self:RefreshArena()
	elseif event == "ARENA_OPPONENT_UPDATE" then
		local unit, status = ...
		self:RefreshArena(false, unit, status)
	elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
		local _, subevent, _, source, _, _, _, _, _, _, _, spell = ...
		if not self.preparing and subevent == "SPELL_CAST_SUCCESS" and source and spell then
			self:TrackCooldown(source, spell)
		end
	else
		local unit = ...
		local frame = self.units[unit]
		if not frame then return end
		if event == "UNIT_PET" or unit == frame.petFrame.unit then
			self:UpdatePet(frame)
		elseif event == "ARENA_CROWD_CONTROL_SPELL_UPDATE" then
			self:SyncCooldown(frame)
		elseif event == "UNIT_AURA" then
			self:UpdateRacial(frame)
		elseif event == "UNIT_NAME_UPDATE" or event == "UNIT_CONNECTION" then
			self:RefreshArena()
		elseif frame:IsShown() and not self.preparing then
			if not frame.unseen and (not frame.live) ~= (not UnitExists(unit)) then
				self:RefreshArena()
			elseif self:UpdateBars(frame) then
				self:UpdateCastBar(frame)
			end
		end
	end
end

addon.eventHandler = CreateFrame("Frame")
addon.eventHandler:SetScript("OnEvent", function(_, event, ...) addon:OnEvent(event, ...) end)
addon.eventHandler:RegisterEvent("ADDON_LOADED")

function sArenaIconStyle()
	return addon.squareClassPortrait
end
