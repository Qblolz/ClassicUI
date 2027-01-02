local L = LibStub("AceLocale-3.0"):GetLocale("ClassicUI")
local M = ClassicUI:NewModule("Buffs")
M.displayName = L["Buffs and debuffs"]

local BUFFS_PER_ROW = 8
local BUTTON_SIZE = 30
local HORIZ_SPACING = 5

local function RowSpacing()
	if SHOW_BUFF_DURATIONS == "1" then
		return 45
	end
	return 35
end

local function SetPointRaw(frame, ...)
	local clearAllPoints = frame.ClearAllPointsBase or frame.ClearAllPoints
	local setPoint = frame.SetPointBase or frame.SetPoint
	clearAllPoints(frame)
	setPoint(frame, ...)
end

local function AnchorAura(button, frame, index, stride)
	local col = (index - 1) % BUFFS_PER_ROW
	local row = math.floor((index - 1) / BUFFS_PER_ROW)
	button:SetScale(1)
	button:SetSize(BUTTON_SIZE, BUTTON_SIZE + 10)
	button:SetHitRectInsets(0, 0, 0, 10)
	SetPointRaw(button, "TOPRIGHT", frame, "TOPRIGHT", -col * (BUTTON_SIZE + HORIZ_SPACING), -row * stride)
	button.Icon:ClearAllPoints()
	if button == BuffFrame.ConsolidatedBuffs then
		button.Icon:SetPoint("CENTER", button, "TOP", 0, -BUTTON_SIZE / 2)
	else
		button.Icon:SetPoint("TOP", button, "TOP", 0, 0)
	end
	button.Duration:ClearAllPoints()
	button.Duration:SetPoint("TOP", button.Icon, "BOTTOM", 0, 0)
end

local function UseClassicGrid(frame)
	return not EditModeManagerFrame:IsEditModeActive()
		and frame:IsInDefaultPosition()
		and frame:AreAllSystemSettingsDefault()
end

local function PlaceDebuffs()
	if not UseClassicGrid(BuffFrame) or not UseClassicGrid(DebuffFrame) then
		return
	end

	local numBuffs = BuffFrame.ConsolidatedBuffs:IsShown() and 1 or 0
	for _, button in ipairs(BuffFrame.auraFrames) do
		if button:IsShown() then
			numBuffs = numBuffs + 1
		end
	end

	local rows = math.ceil(numBuffs / BUFFS_PER_ROW)
	local offsetY
	if rows < 2 then
		offsetY = 2 * RowSpacing()
	else
		offsetY = BUTTON_SIZE + rows * RowSpacing()
	end
	SetPointRaw(DebuffFrame, "TOPRIGHT", BuffFrame, "TOPRIGHT", 0, -offsetY)
end

local function AdjustForStatus(statusFrame, x, y)
	if statusFrame and statusFrame:IsShown() then
		return math.min(x, -205), math.min(y, -statusFrame:GetHeight())
	end
	return x, y
end

local function PlaceBuffs()
	if EditModeManagerFrame:IsEditModeActive() then
		return
	end

	if UseClassicGrid(BuffFrame) then
		local x, y = -180, -13
		if MinimapCluster and MinimapCluster:IsInDefaultPosition() then
			x = -180 * MinimapCluster:GetScale()
		end
		x, y = AdjustForStatus(TicketStatusFrame, x, y)
		x, y = AdjustForStatus(GMChatStatusFrame, x, y)
		SetPointRaw(BuffFrame, "TOPRIGHT", UIParent, "TOPRIGHT", x, y)
	end
	PlaceDebuffs()
end

local classicBuffs, classicDebuffs

local function RestoreHitRects(frame)
	for _, button in ipairs(frame.auraFrames) do
		button:SetHitRectInsets(0, 0, 0, 0)
	end
end

local function SetConsolidatedIcon(classic)
	local consolidated = BuffFrame.ConsolidatedBuffs
	if classic then
		consolidated.Icon:SetTexCoord(0, 0.5, 0, 1)
		consolidated.Icon:SetSize(64, 64)
		SetPointRaw(consolidated.Count, "BOTTOMRIGHT", consolidated, "TOPRIGHT", -2, 2 - BUTTON_SIZE)
		SetPointRaw(consolidated.Tooltip, "TOPLEFT", consolidated, "TOPLEFT", 0, -BUTTON_SIZE)
		consolidated.Tooltip.Auras:SetScale(0.66)
	else
		consolidated:SetHitRectInsets(0, 0, 0, 0)
		consolidated.Icon:SetTexCoord(0.109375, 0.390625, 0.21875, 0.78125)
		consolidated.Icon:SetSize(30, 30)
		SetPointRaw(consolidated.Count, "BOTTOMRIGHT", consolidated.Icon, "BOTTOMRIGHT", -2, 2)
		SetPointRaw(consolidated.Tooltip, "TOPLEFT", consolidated.Icon, "BOTTOMLEFT", 0, 0)
		consolidated.Tooltip.Auras:SetScale(1)
	end
end

local function LayoutBuffs()
	if not UseClassicGrid(BuffFrame) then
		if classicBuffs then
			classicBuffs = false
			RestoreHitRects(BuffFrame)
			SetConsolidatedIcon(false)
		end
		return
	end

	if not classicBuffs then
		classicBuffs = true
		SetConsolidatedIcon(true)
	end

	local stride = RowSpacing()
	local consolidated = BuffFrame.ConsolidatedBuffs
	local offset
	if consolidated:IsShown() then
		offset = 1
		AnchorAura(consolidated, BuffFrame, 1, stride)
	else
		offset = 0
	end

	for index, aura in ipairs(BuffFrame.auraFrames) do
		AnchorAura(aura, BuffFrame, index + offset, stride)
	end

	SetPointRaw(BuffFrame.CollapseAndExpandButton, "TOPRIGHT", BuffFrame, "TOPRIGHT", -BUFFS_PER_ROW * (BUTTON_SIZE + HORIZ_SPACING), 0)
	PlaceDebuffs()
end

local function LayoutDebuffs()
	if not UseClassicGrid(DebuffFrame) then
		if classicDebuffs then
			classicDebuffs = false
			RestoreHitRects(DebuffFrame)
		end
		return
	end

	classicDebuffs = true
	local stride = RowSpacing()
	for index, button in ipairs(DebuffFrame.auraFrames) do
		if button:IsShown() then
			AnchorAura(button, DebuffFrame, index, stride)
		end
	end
end

local function RestoreDebuffBorder(border)
	border:SetSize(40, 40)
	border:SetVertexColor(1, 1, 1, 1)
end

local function StyleDebuffBorder(button, info)
	info = info or button.buttonInfo
	if not info or button.auraType ~= "Debuff" or button.isExample then
		return
	end

	local border = button.DebuffBorder
	if not border then
		return
	end
	local parent = button:GetParent()
	local displayInfo = AuraUtil.GetDebuffDisplayInfoTable and AuraUtil.GetDebuffDisplayInfoTable()
	local dispelInfo = displayInfo and displayInfo[info.debuffType]
	if EditModeManagerFrame:IsEditModeActive() or (parent and parent.showDispelType and dispelInfo and dispelInfo.dispelAtlas) then
		RestoreDebuffBorder(border)
		return
	end

	border:SetTexture("Interface\\Buttons\\UI-Debuff-Overlays")
	border:SetTexCoord(0.296875, 0.5703125, 0, 0.515625)
	border:SetSize(33, 32)
	local color = DebuffTypeColor[info.debuffType or "none"] or DebuffTypeColor.none
	border:SetVertexColor(color.r, color.g, color.b, 1)
end

local function Refresh()
	LayoutBuffs()
	LayoutDebuffs()
	PlaceBuffs()
end

local function RestoreAuraLayout(frame)
	if frame:IsInDefaultPosition() then
		frame:ApplySystemAnchor()
	end
	frame:UpdateAuraContainerAnchor()
	frame:UpdateGridLayout()
end

function M:OnEnable()
	for _, button in ipairs(DebuffFrame.auraFrames) do
		hooksecurefunc(button, "Update", StyleDebuffBorder)
		StyleDebuffBorder(button, button.buttonInfo)
	end

	self:SecureHook(BuffFrame, "UpdateGridLayout", LayoutBuffs)
	self:SecureHook(BuffFrame, "UpdateAuraButtons", PlaceDebuffs)
	self:SecureHook(DebuffFrame, "UpdateGridLayout", LayoutDebuffs)
	self:SecureHook(BuffFrame, "ApplySystemAnchor", PlaceBuffs)
	self:SecureHook(DebuffFrame, "ApplySystemAnchor", PlaceDebuffs)
	self:SecureHook("UIParent_UpdateTopFramePositions", PlaceBuffs)
	if MinimapCluster then
		self:SecureHook(MinimapCluster, "UpdateSystemSettingSize", PlaceBuffs)
	end
	self:SecureHook("BuffFrame_UpdatePositions", Refresh)

	EventRegistry:RegisterCallback("EditMode.Enter", function()
		for _, button in ipairs(DebuffFrame.auraFrames) do
			if button.DebuffBorder then
				RestoreDebuffBorder(button.DebuffBorder)
			end
		end
		RestoreAuraLayout(BuffFrame)
		RestoreAuraLayout(DebuffFrame)
	end, M)
	EventRegistry:RegisterCallback("EditMode.Exit", Refresh, M)

	Refresh()
end
