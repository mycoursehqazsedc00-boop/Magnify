local _G = getfenv(0)

local COORD_UPDATE_INTERVAL = 0.05
local coordUpdater = nil
local lastCursorText = nil
local lastPlayerText = nil
local hooksInstalled = false
local playerPosBuf = nil

-- Returns live player coords (0..1, 0..1), falling back to ClassicAPI C_Map when viewing another zone
local function GetLivePlayerCoords()
	local px, py = GetPlayerMapPosition("player")
	if px and py and (px > 0 or py > 0) then
		return px, py
	end
	if type(C_Map) == "table"
	   and type(C_Map.GetBestMapForUnit) == "function"
	   and type(C_Map.GetPlayerMapPosition) == "function" then
		local okId, mapID = pcall(C_Map.GetBestMapForUnit, "player")
		if okId and mapID then
			local okPos, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player", playerPosBuf)
			if okPos and pos then
				playerPosBuf = pos
				local x, y
				if type(pos.GetXY) == "function" then
					x, y = pos:GetXY()
				else
					x, y = pos.x, pos.y
				end
				if x and y and (x > 0 or y > 0) then
					return x, y
				end
			end
		end
	end
	return nil, nil
end

-- Dynamically update coordinate & zoom indicator positions based on map mode
local function UpdateCoordinatePosition()
	if not WorldMapFrameScrollFrame then return end
	local yOffset = (WORLDMAP_WINDOWED == 1) and -20 or -24

	local myCoords = _G["MagnifyCoordsFrame"]
	local myPlayer = _G["MagnifyPlayerFrame"]
	local zoomBtn = _G["MagnifyZoomIndicator"]

	if myCoords then
		myCoords:ClearAllPoints()
		myCoords:SetPoint("BOTTOMLEFT", WorldMapFrameScrollFrame, "BOTTOMLEFT", 10, yOffset)
	end

	if myPlayer then
		myPlayer:ClearAllPoints()
		myPlayer:SetPoint("BOTTOMRIGHT", WorldMapFrameScrollFrame, "BOTTOMRIGHT", -10, yOffset)
	end

	if zoomBtn then
		zoomBtn:ClearAllPoints()
		zoomBtn:SetPoint("BOTTOM", WorldMapFrameScrollFrame, "BOTTOM", 0, yOffset)
	end
end

-- Throttled coordinate updater (parented to WorldMapFrame so it uses 0 CPU when map is hidden)
local function CoordUpdater_OnUpdate()
	this.elapsed = (this.elapsed or 0) + arg1
	if this.elapsed < COORD_UPDATE_INTERVAL then return end
	this.elapsed = 0

	local myCoords = _G["MagnifyCoordsFrame"]
	local myPlayer = _G["MagnifyPlayerFrame"]
	if not myCoords or not myPlayer then return end

	-- Cursor coordinates (only when cursor is inside the visible map viewport)
	local cursorStr = "Cursor: N/A"
	if WorldMapFrameScrollFrame and MouseIsOver(WorldMapFrameScrollFrame) then
		local x, y = GetCursorPosition()
		local scale = WorldMapDetailFrame:GetEffectiveScale()
		if scale and scale > 0 then
			x = x / scale
			y = y / scale

			local left = WorldMapDetailFrame:GetLeft()
			local top = WorldMapDetailFrame:GetTop()
			local width = WorldMapDetailFrame:GetWidth()
			local height = WorldMapDetailFrame:GetHeight()

			if left and top and width and height and width > 0 and height > 0 then
				local cx = (x - left) / width
				local cy = (top - y) / height
				if cx >= 0 and cy >= 0 and cx <= 1 and cy <= 1 then
					cursorStr = string.format("Cursor: %.1f / %.1f", cx * 100, cy * 100)
				end
			end
		end
	end
	if cursorStr ~= lastCursorText then
		lastCursorText = cursorStr
		myCoords.text:SetText(cursorStr)
	end

	-- Player coordinates (stays live across zones when ClassicAPI C_Map is available)
	local playerStr = "Player: N/A"
	local px, py = GetLivePlayerCoords()
	if px and py and (px > 0 or py > 0) then
		playerStr = string.format("Player: %.1f / %.1f", px * 100, py * 100)
	end
	if playerStr ~= lastPlayerText then
		lastPlayerText = playerStr
		myPlayer.text:SetText(playerStr)
	end
end

-- Clickable zoom level indicator ("Zoom: 1.6x")
local function EnsureZoomIndicator()
	if not WorldMapFrame then return nil end
	local zoomBtn = _G["MagnifyZoomIndicator"]
	if not zoomBtn then
		zoomBtn = CreateFrame("Button", "MagnifyZoomIndicator", WorldMapFrame)
		zoomBtn:SetWidth(110)
		zoomBtn:SetHeight(20)
		zoomBtn:SetFrameStrata("FULLSCREEN_DIALOG")

		zoomBtn.text = zoomBtn:CreateFontString(nil, "OVERLAY", "GameFontWhite")
		zoomBtn.text:SetTextColor(1, 0.82, 0)
		zoomBtn.text:SetAllPoints()
		zoomBtn.text:SetJustifyH("CENTER")

		zoomBtn:SetScript("OnClick", function()
			Magnify_ResetZoom()
		end)
		zoomBtn:SetScript("OnEnter", function()
			this.text:SetTextColor(1, 1, 1)
			GameTooltip:SetOwner(this, "ANCHOR_TOP")
			GameTooltip:SetText("Click to reset map zoom", 1, 0.82, 0)
			GameTooltip:AddLine("Middle-Click map: center on player", 0.8, 0.8, 0.8)
			GameTooltip:AddLine("Shift + Scroll: fast zoom", 0.8, 0.8, 0.8)
			GameTooltip:AddLine("Shift + Right-Click map: share cursor coords", 0.8, 0.8, 0.8)
			GameTooltip:Show()
		end)
		zoomBtn:SetScript("OnLeave", function()
			this.text:SetTextColor(1, 0.82, 0)
			GameTooltip:Hide()
		end)
		zoomBtn:Hide()
	end
	return zoomBtn
end

function Magnify_UpdateZoomIndicator()
	local zoomBtn = EnsureZoomIndicator()
	if not zoomBtn or not WorldMapDetailFrame or not WorldMapFrameScrollFrame then return end

	if WorldMapFrameScrollFrame.zoomedIn then
		local scale = WorldMapDetailFrame:GetScale()
		local relZoom = (MAGNIFY_MIN_ZOOM and MAGNIFY_MIN_ZOOM > 0) and (scale / MAGNIFY_MIN_ZOOM) or scale
		zoomBtn.text:SetText(string.format("Zoom: %.1fx", relZoom))
		zoomBtn:Show()
	else
		zoomBtn:Hide()
	end
end

function Magnify_UpdateCoordsVisibility()
	local show = not Magnify_Settings or Magnify_Settings['show_coords'] ~= false
	local myCoords = _G["MagnifyCoordsFrame"]
	local myPlayer = _G["MagnifyPlayerFrame"]

	if myCoords then
		if show then myCoords:Show() else myCoords:Hide() end
	end
	if myPlayer then
		if show then myPlayer:Show() else myPlayer:Hide() end
	end
	if coordUpdater then
		if show then
			coordUpdater.elapsed = COORD_UPDATE_INTERVAL
			coordUpdater:SetScript("OnUpdate", CoordUpdater_OnUpdate)
		else
			coordUpdater:SetScript("OnUpdate", nil)
		end
	end
end

-- Custom coordinate replacement (creates frames & single updater once)
local function ReplaceCoordinates()
	if not WorldMapFrame or not WorldMapDetailFrame then return end

	local show = not Magnify_Settings or Magnify_Settings['show_coords'] ~= false

	-- Disable ShaguTweaks coordinate logic if present and Magnify coords are active
	if show and WorldMapButton then
		if WorldMapButton.coords then
			WorldMapButton.coords:SetScript("OnUpdate", nil)
			WorldMapButton.coords:Hide()
		end
		if WorldMapButton.player then
			WorldMapButton.player:SetScript("OnUpdate", nil)
			WorldMapButton.player:Hide()
		end
	end

	-- Reuse or create coordinate frames (player frame is a clickable Button to share coords in chat)
	local myCoords = _G["MagnifyCoordsFrame"] or CreateFrame("Frame", "MagnifyCoordsFrame", WorldMapFrame)
	local myPlayer = _G["MagnifyPlayerFrame"] or CreateFrame("Button", "MagnifyPlayerFrame", WorldMapFrame)

	if not myCoords.text then
		myCoords:SetWidth(155)
		myCoords:SetHeight(20)
		myCoords:SetFrameStrata("FULLSCREEN_DIALOG")
		myCoords.text = myCoords:CreateFontString(nil, "OVERLAY", "GameFontWhite")
		myCoords.text:SetTextColor(1, 0.82, 0) -- gold
		myCoords.text:SetAllPoints()
		myCoords.text:SetJustifyH("LEFT")
	end

	if not myPlayer.text then
		myPlayer:SetWidth(155)
		myPlayer:SetHeight(20)
		myPlayer:SetFrameStrata("FULLSCREEN_DIALOG")
		myPlayer.text = myPlayer:CreateFontString(nil, "OVERLAY", "GameFontWhite")
		myPlayer.text:SetTextColor(1, 0.82, 0) -- gold
		myPlayer.text:SetAllPoints()
		myPlayer.text:SetJustifyH("RIGHT")

		myPlayer:SetScript("OnClick", function()
			local px, py = GetLivePlayerCoords()
			if px and py and (px > 0 or py > 0) and Magnify_ShareCoordsToChat then
				Magnify_ShareCoordsToChat(GetRealZoneText() or "", px * 100, py * 100)
			end
		end)
		myPlayer:SetScript("OnEnter", function()
			this.text:SetTextColor(1, 1, 1)
			GameTooltip:SetOwner(this, "ANCHOR_TOP")
			GameTooltip:SetText("Click to share player coordinates in chat", 1, 0.82, 0)
			GameTooltip:Show()
		end)
		myPlayer:SetScript("OnLeave", function()
			this.text:SetTextColor(1, 0.82, 0)
			GameTooltip:Hide()
		end)
	end

	EnsureZoomIndicator()
	UpdateCoordinatePosition()

	-- Create a single throttled updater parented to WorldMapFrame
	if not coordUpdater then
		coordUpdater = CreateFrame("Frame", nil, WorldMapFrame)
		coordUpdater.elapsed = COORD_UPDATE_INTERVAL
	end

	Magnify_UpdateCoordsVisibility()
	Magnify_UpdateZoomIndicator()
end

-- LevelRange tooltip fix
local function FixLevelRangeTooltip()
	if IsAddOnLoaded("LevelRange-Turtle") and LevelRangeTooltip then
		LevelRangeTooltip:ClearAllPoints()
		LevelRangeTooltip:SetPoint("BOTTOMLEFT", WorldMapFrame, "BOTTOMLEFT", 10, 50)
		LevelRangeTooltip:SetFrameStrata("TOOLTIP")

		if not LevelRangeTooltip._magnifyOverride then
			LevelRangeTooltip._magnifyOverride = true
			local originalSetPoint = LevelRangeTooltip.SetPoint
			LevelRangeTooltip.SetPoint = function(self, anchor, parent, relAnchor, x, y)
				originalSetPoint(self, "BOTTOMLEFT", WorldMapFrame, "BOTTOMLEFT", 10, 50)
				self:SetFrameStrata("TOOLTIP")
			end
		end
	end
end

-- Main addon layout handler
local function HandleAddons()
	-- Cartographer
	if IsAddOnLoaded('Cartographer') then
		local goToButton = _G['CartographerGoToButton']
		if goToButton then
			goToButton:ClearAllPoints()
			goToButton:SetPoint('TOPLEFT', WorldMapPositioningGuide, 12, -35)
		end

		local optionsButton = _G['CartographerOptionsButton']
		if optionsButton then
			optionsButton:ClearAllPoints()
			optionsButton:SetPoint('TOPRIGHT', WorldMapPositioningGuide, -12, -35)
		end

		local holder = _G['CartographerLookNFeelOverlayHolder']
		if holder and WorldMapButton then
			WorldMapButton:SetParent(holder)
		end
	end

	-- ShaguTweaks scroll frame layout
	if IsAddOnLoaded('ShaguTweaks') and WorldMapFrameScrollFrame then
		local offsetY = -48
		if ShaguTweaks_config and ShaguTweaks_config["WorldMap Window"] == 1 then
			offsetY = (WORLDMAP_WINDOWED == 1) and -24 or -48
		end
		WorldMapFrameScrollFrame:ClearAllPoints()
		WorldMapFrameScrollFrame:SetPoint('TOP', WorldMapFrame, 0, offsetY)
	end

	-- pfQuest
	if IsAddOnLoaded('pfQuest') then
		local dropdown = _G['pfQuestMapDropdown']
		if dropdown then
			dropdown:ClearAllPoints()
			dropdown:SetParent(WorldMapFrame)
			dropdown:SetFrameStrata('FULLSCREEN_DIALOG')
			if WORLDMAP_WINDOWED and WORLDMAP_WINDOWED == 1 then
				dropdown:SetPoint('TOPRIGHT', 'WorldMapPositioningGuide', 0, -36)
			else
				dropdown:SetPoint('TOPRIGHT', 'WorldMapPositioningGuide', 0, -80)
			end
		end
	end

	-- pfUI
	if IsAddOnLoaded('pfUI') and pfUI and pfUI.map and WorldMapFrameScrollFrame then
		WorldMapFrameScrollFrame:ClearAllPoints()
		WorldMapFrameScrollFrame:SetPoint('TOP', WorldMapFrame, 0, -48)
	end

	-- ShaguTweaks-extras map reveal checkbox fix
	local mapReveal = _G["shagutweaks_mapreveal_onmap"]
	if mapReveal and WorldMapFrameScrollFrame then
		mapReveal:SetParent(WorldMapFrame)
		mapReveal:SetFrameStrata('FULLSCREEN_DIALOG')
		mapReveal:ClearAllPoints()
		mapReveal:SetPoint('TOPLEFT', WorldMapFrameScrollFrame, 'TOPLEFT', 1, 19)
	end

	-- Apply coordinate and tooltip fixes
	ReplaceCoordinates()
	FixLevelRangeTooltip()
end

-- Install minimize/maximize hooks safely after all addons have loaded
local function InstallWindowHooks()
	if hooksInstalled then return end
	hooksInstalled = true

	if type(_G["WorldMapFrame_Minimize"]) == "function" then
		local oldMinimize = _G["WorldMapFrame_Minimize"]
		_G["WorldMapFrame_Minimize"] = function()
			oldMinimize()
			if WorldMapFrameScrollFrame then
				MAGNIFY_MIN_ZOOM = 0.7
				WorldMapFrameScrollFrame:SetWidth(702)
				WorldMapFrameScrollFrame:SetHeight(468)
				WorldMapFrameScrollFrame:ClearAllPoints()
				WorldMapFrameScrollFrame:SetPoint('TOP', WorldMapFrame, 2, -24)
				WorldMapFrameScrollFrame:SetScrollChild(WorldMapDetailFrame)
				WorldMapButton:SetScale(1)
				WorldMapFrameAreaFrame:SetParent(WorldMapFrame)
				WorldMapFrameAreaFrame:ClearAllPoints()
				WorldMapFrameAreaFrame:SetPoint('TOP', WorldMapFrame, 0, -15)
				WorldMapFrameAreaFrame:SetFrameStrata('FULLSCREEN_DIALOG')
				Magnify_ResetZoom()
			end
			HandleAddons()
		end
	end

	if type(_G["WorldMapFrame_Maximize"]) == "function" then
		local oldMaximize = _G["WorldMapFrame_Maximize"]
		_G["WorldMapFrame_Maximize"] = function()
			oldMaximize()
			if WorldMapFrameScrollFrame then
				MAGNIFY_MIN_ZOOM = 1
				WorldMapFrameScrollFrame:SetWidth(1002)
				WorldMapFrameScrollFrame:SetHeight(668)
				WorldMapFrameScrollFrame:ClearAllPoints()
				WorldMapFrameScrollFrame:SetPoint('TOP', WorldMapFrame, 0, -70)
				WorldMapFrameScrollFrame:SetScrollChild(WorldMapDetailFrame)
				WorldMapFrameAreaFrame:SetParent(WorldMapFrame)
				WorldMapFrameAreaFrame:ClearAllPoints()
				WorldMapFrameAreaFrame:SetPoint('TOP', WorldMapFrame, 0, -60)
				WorldMapFrameAreaFrame:SetFrameStrata('FULLSCREEN_DIALOG')
				Magnify_ResetZoom()
			end
			HandleAddons()
		end
	end
end

-- Single event handler for login & addon layout compatibility
local compatHandler = CreateFrame('Frame')
compatHandler:RegisterEvent('PLAYER_LOGIN')
compatHandler:RegisterEvent('PLAYER_ENTERING_WORLD')
compatHandler:SetScript('OnEvent', function()
	if event == 'PLAYER_LOGIN' then
		InstallWindowHooks()
	elseif event == 'PLAYER_ENTERING_WORLD' then
		InstallWindowHooks()
		if WORLDMAP_WINDOWED == 1 and WorldMapFrameScrollFrame and WorldMapFrameScrollFrame:GetWidth() > 800 and type(_G["WorldMapFrame_Minimize"]) == "function" then
			_G["WorldMapFrame_Minimize"]()
		else
			HandleAddons()
		end
		this:UnregisterEvent('PLAYER_ENTERING_WORLD')
	end
end)
