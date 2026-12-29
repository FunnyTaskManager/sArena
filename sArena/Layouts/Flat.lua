local addonName, addon = ...
local layout = addon:AddLayout("Flat", "Flat")

function layout:SetFrameStyle(frame, db)
	frame.name:ClearAllPoints()
	frame.classPortrait:ClearAllPoints()
	frame.healthbar:ClearAllPoints()
	frame.manabar:ClearAllPoints()
	frame.texture:ClearAllPoints()
	frame.backgroundFrame:ClearAllPoints()

	local height = db.healthBarHeight + db.powerBarHeight
	local portrait = math.max(1, math.min(height - 2, db.width - 16))
	local barWidth = db.width - portrait - 4
	frame:SetSize(db.width, height + 2)
	frame.classPortrait:SetSize(portrait, portrait)
	frame.texture:Hide()
	addon.squareClassPortrait = true

	if db.barTexture == "Interface\\TargetingFrame\\UI-StatusBar" then
		frame.healthbar:SetStatusBarTexture("Interface\\AddOns\\sArena\\Media\\statusbar")
		frame.manabar:SetStatusBarTexture("Interface\\AddOns\\sArena\\Media\\statusbar")
	end

	frame.healthbar:SetSize(barWidth, db.healthBarHeight)
	frame.manabar:SetSize(barWidth, db.powerBarHeight)

	frame.backgroundFrame:Show()
	frame.backgroundFrame:SetSize(db.width + 4, height + 6)

	if db.mirroredFrames then
		frame.classPortrait:SetPoint("TOPLEFT", 0, -2)
		frame.name:SetPoint("TOPLEFT", frame.classPortrait, 0, 18)
		frame.backgroundFrame:SetPoint("TOPLEFT", frame.classPortrait, -2, 4)
		frame.healthbar:SetPoint("TOPLEFT", frame.classPortrait, "TOPRIGHT", 2, 2)
		frame.manabar:SetPoint("TOPLEFT", frame.healthbar, "BOTTOMLEFT", 0, -2)
	else
		frame.healthbar:SetPoint("TOPLEFT")
		frame.name:SetPoint("TOPLEFT", frame.healthbar, 0, 16)
		frame.backgroundFrame:SetPoint("TOPLEFT", frame.healthbar, -2, 2)
		frame.classPortrait:SetPoint("TOPLEFT", frame.healthbar, "TOPRIGHT", 2, -2)
		frame.manabar:SetPoint("TOPLEFT", frame.healthbar, "BOTTOMLEFT", 0, -2)
	end
end
