local addonName, addon = ...
local module = addon:CreateModule("Cast Bars")

module.defaultSettings = {
	enable = true,
	x = -128,
	y = -3,
	scale = 1,
	width = 80,
}

module.optionsTable = {
	enable = {
		order = 1,
		type = "toggle",
		name = "Enable",
		set = module.UpdateSettings,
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
		step = 0.01,
		bigStep = 0.1,
		set = module.UpdateSettings,
	},
	width = {
		order = 4,
		type = "range",
		name = "Width",
		min = 10,
		max = 400,
		step = 1,
		bigStep = 5,
		set = module.UpdateSettings,
	},
}

function module:Initialize(frame)
	local bar = CreateFrame("StatusBar", nil, frame, "ArenaUnitFrameCastingBarTemplate")
	bar:SetMovable(true)
	bar:SetFrameLevel(frame:GetFrameLevel() + 3)
	addon:SetupDrag(self, bar)
	frame.CastingBar = bar
end

function module:ApplySettings()
	for _, frame in ipairs(addon.frames) do
		local bar = frame.CastingBar
		bar:ClearAllPoints()
		bar:SetScale(self.db.scale)
		bar:SetWidth(self.db.width)
		bar:SetPoint("CENTER", frame, "CENTER", self.db.x, self.db.y)
	end
end

function addon:UpdateCastBar(frame)
	local bar = frame.CastingBar
	local enabled = module.db.enable and frame:IsShown()
	local unit = enabled and frame.live and not frame.dead and frame.unit or nil
	bar.showCastbar = enabled
	CastingBarFrame_SetUnit(bar, unit, false, true)
	bar:EnableMouse(self.testMode and enabled)
	if self.testMode and enabled then
		local name, _, icon = GetSpellInfo(118)
		bar.fadeOut, bar.flash, bar.casting, bar.channeling = nil, nil, nil, nil
		bar:SetAlpha(1)
		bar.Icon:SetTexture(icon or QUESTION_MARK_ICON)
		bar.Icon:Show()
		bar.Text:SetText(name or SPELLS)
		bar.BorderShield:Hide()
		bar.Flash:Hide()
		bar.Spark:ClearAllPoints()
		bar.Spark:SetPoint("CENTER", bar, "LEFT", bar:GetWidth() * 0.5, bar.Spark.offsetY or 0)
		bar.Spark:Show()
		bar:SetMinMaxValues(0, 100)
		bar:SetValue(50)
		bar:Show()
	elseif not unit then
		bar:Hide()
	end
end
