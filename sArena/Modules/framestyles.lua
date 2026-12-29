local addonName, addon = ...
local module = addon:CreateModule("Frame Styles")

module.defaultSettings = {
	frameStyle = "Blizz Arena",
	mirroredFrames = false,
	barTexture = "Interface\\TargetingFrame\\UI-StatusBar",
	width = 150,
	height = 32,
	healthBarHeight = 18,
	powerBarHeight = 8,
	healthBarFontSize = 12,
	powerBarFontSize = 12,
}

module.optionsTable = {
	frameStyle = {
		order = 1,
		type = "select",
		name = "Style",
		values = addon:GetLayouts(),
		set = module.UpdateSettings,
	},
	barTexture = {
		order = 2,
		type = "select",
		name = "Bar Textures",
		values = {
			["Interface\\TargetingFrame\\UI-StatusBar"] = "Default",
			["Interface\\RaidFrame\\Raid-Bar-Hp-Fill"] = "Raid",
		},
		set = module.UpdateSettings,
	},
	width = {
		order = 3,
		name = "Width (for custom Styles)",
		type = "range",
		min = 40,
		max = 400,
		step = 1,
		set = module.UpdateSettings,
	},
	break1 = {
		order = 4,
		type = "header",
		name = "",
	},
	healthBarHeight = {
		order = 6,
		name = "Health Bar Height (for custom Styles)",
		type = "range",
		min = 1,
		max = 50,
		step = 1,
		set = module.UpdateSettings,
	},
	powerBarHeight = {
		order = 6,
		name = "Power Bar Height (for custom Styles)",
		type = "range",
		min = 1,
		max = 50,
		step = 1,
		set = module.UpdateSettings,
	},
	healthBarFontSize = {
		order = 7,
		name = "Health Bar Font Size",
		type = "range",
		min = 0,
		max = 50,
		step = 1,
		set = module.UpdateSettings,
	},
	powerBarFontSize = {
		order = 8,
		name = "Power Bar Font Size",
		type = "range",
		min = 0,
		max = 50,
		step = 1,
		set = module.UpdateSettings,
	},
	mirroredFrames = {
		order = 9,
		type = "toggle",
		name = "Mirrored Frames",
		set = module.UpdateSettings,
	},
}

local function SetBarFont(bar, size)
	local text = bar.TextString
	if size > 0 then
		local font, _, flags = text:GetFont()
		text:SetFont(font, size, flags)
	end
	text:SetShown(size > 0)
end

function module:ApplySettings()
	local db = self.db
	local layout = addon.layouts[db.frameStyle] or addon.layouts["Blizz Arena"]
	for _, frame in ipairs(addon.frames) do
		frame.healthbar:SetStatusBarTexture(db.barTexture)
		frame.manabar:SetStatusBarTexture(db.barTexture)
		frame.CastingBar:SetStatusBarTexture(db.barTexture)
		layout:SetFrameStyle(frame, db)
		frame.name:SetWidth(frame.healthbar:GetWidth())
		SetBarFont(frame.healthbar, db.healthBarFontSize)
		SetBarFont(frame.manabar, db.powerBarFontSize)
	end
end

function addon:SetPortrait(frame, specIcon)
	local coords = CLASS_ICON_TCOORDS[frame.class]
	local portrait = frame.classPortrait
	if coords then
		portrait:SetTexture(self.squareClassPortrait and "Interface\\WorldStateFrame\\ICONS-CLASSES" or "Interface\\TargetingFrame\\UI-Classes-Circles")
		portrait:SetTexCoord(unpack(coords))
	else
		portrait:SetTexture(specIcon or QUESTION_MARK_ICON)
		portrait:SetTexCoord(0, 1, 0, 1)
	end
end
