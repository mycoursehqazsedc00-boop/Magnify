MAGNIFY_MIN_ZOOM = 1.0
MAGNIFY_MAX_ZOOM = 1.6
MAGNIFY_ZOOM_STEP = 0.2
MAGNIFY_PLAYER_FLASH_INTERVAL = 0.25
MAGNIFY_PLAYER_FLASH_COUNT = 10

local DEFAULT_SETTINGS = {
	['arrow_flash'] = true,
	['arrow_scale'] = 1,
	['max_zoom'] = 1.6,
	['zoom_step'] = 0.2,
	['zoom_reset'] = false,
	['pin_scale'] = true,
	['show_coords'] = true
}

local WorldMapPlayerModel = nil

-- upvalues & precomputed math constants
local abs = math.abs
local cos, sin = math.cos, math.sin
local min, max = math.min, math.max
local SQRT2 = math.sqrt(2)
local PI_025 = 0.25 * math.pi
local PI_075 = 0.75 * math.pi
local PI_125 = 1.25 * math.pi

local GetCursorPosition = GetCursorPosition
local GetPlayerMapPosition = GetPlayerMapPosition
local GetCurrentMapContinent = GetCurrentMapContinent
local GetCurrentMapZone = GetCurrentMapZone
local IsShiftKeyDown = IsShiftKeyDown
local IsAltKeyDown = IsAltKeyDown
local getglobal = getglobal

-- cached state to avoid redundant per-frame updates
local lastPlayerX = nil
local lastPlayerY = nil
local lastFacing = nil
local lastArrowSize = nil
local lastPinScaleFactor = nil
local lastMapContinent = nil
local lastMapZone = nil

-- list of map pin frame names to inverse-scale when zoomed in
local PIN_FRAME_NAMES = {}
do
	local idx = 1
	local i
	for i = 1, 4 do
		PIN_FRAME_NAMES[idx] = 'WorldMapParty' .. i
		idx = idx + 1
	end
	for i = 1, 40 do
		PIN_FRAME_NAMES[idx] = 'WorldMapRaid' .. i
		idx = idx + 1
	end
	PIN_FRAME_NAMES[idx] = 'WorldMapCorpse'
	idx = idx + 1
	PIN_FRAME_NAMES[idx] = 'WorldMapDeathRelease'
end
local PIN_FRAME_COUNT = table.getn(PIN_FRAME_NAMES)

function Magnify_EnsureSettings()
	if type(Magnify_Settings) ~= 'table' then
		Magnify_Settings = {}
	end
	for k, v in pairs(DEFAULT_SETTINGS) do
		if Magnify_Settings[k] == nil then
			Magnify_Settings[k] = v
		end
	end
	-- sanitize numeric values in case of corrupted SavedVariables
	if type(Magnify_Settings['arrow_scale']) ~= 'number' or Magnify_Settings['arrow_scale'] < 0.2 or Magnify_Settings['arrow_scale'] > 5 then
		Magnify_Settings['arrow_scale'] = DEFAULT_SETTINGS['arrow_scale']
	end
	if type(Magnify_Settings['max_zoom']) ~= 'number' or Magnify_Settings['max_zoom'] < 1.2 or Magnify_Settings['max_zoom'] > 5 then
		Magnify_Settings['max_zoom'] = DEFAULT_SETTINGS['max_zoom']
	end
	if type(Magnify_Settings['zoom_step']) ~= 'number' or Magnify_Settings['zoom_step'] < 0.05 or Magnify_Settings['zoom_step'] > 1 then
		Magnify_Settings['zoom_step'] = DEFAULT_SETTINGS['zoom_step']
	end
end

function Magnify_ResetSettings()
	Magnify_Settings = {}
	for k, v in pairs(DEFAULT_SETTINGS) do
		Magnify_Settings[k] = v
	end
	Magnify_ApplySettings()
end

function Magnify_UpdatePinScales(mapScale, force)
	if not mapScale or mapScale <= 0 then
		mapScale = WorldMapDetailFrame and WorldMapDetailFrame:GetScale() or 1
	end

	local enabled = Magnify_Settings and Magnify_Settings['pin_scale']
	local factor = enabled and (1 / mapScale) or 1

	if not force and lastPinScaleFactor and abs(lastPinScaleFactor - factor) < 0.0005 then
		return
	end
	lastPinScaleFactor = factor

	local i
	for i = 1, PIN_FRAME_COUNT do
		local pin = getglobal(PIN_FRAME_NAMES[i])
		if pin then
			if not pin._magnifyBaseW then
				local w = pin:GetWidth()
				local h = pin:GetHeight()
				pin._magnifyBaseW = (w and w > 0) and w or 16
				pin._magnifyBaseH = (h and h > 0) and h or 16
			end
			pin:SetWidth(pin._magnifyBaseW * factor)
			pin:SetHeight(pin._magnifyBaseH * factor)
		end
	end
end

function Magnify_UpdateScrollBounds(scale)
	if not WorldMapFrameScrollFrame or not WorldMapDetailFrame then return end
	if not scale or scale <= 0 then
		scale = WorldMapDetailFrame:GetScale()
	end
	local maxX = ((WorldMapDetailFrame:GetWidth() * scale) - WorldMapFrameScrollFrame:GetWidth()) / scale
	local maxY = ((WorldMapDetailFrame:GetHeight() * scale) - WorldMapFrameScrollFrame:GetHeight()) / scale
	WorldMapFrameScrollFrame.maxX = max(0, maxX)
	WorldMapFrameScrollFrame.maxY = max(0, maxY)
	WorldMapFrameScrollFrame.zoomedIn = (scale > MAGNIFY_MIN_ZOOM + 0.001)
end

function Magnify_ApplySettings()
	Magnify_EnsureSettings()
	MAGNIFY_MAX_ZOOM = Magnify_Settings['max_zoom']
	MAGNIFY_ZOOM_STEP = Magnify_Settings['zoom_step']

	if WorldMapDetailFrame and WorldMapFrameScrollFrame then
		local curScale = WorldMapDetailFrame:GetScale()
		local maxZoom = max(MAGNIFY_MIN_ZOOM, MAGNIFY_MAX_ZOOM)
		if curScale > maxZoom then
			WorldMapDetailFrame:SetScale(maxZoom)
			Magnify_UpdateScrollBounds(maxZoom)
			local curH = -WorldMapFrameScrollFrame:GetHorizontalScroll()
			local curV = WorldMapFrameScrollFrame:GetVerticalScroll()
			WorldMapFrameScrollFrame:SetHorizontalScroll(-min(max(0, curH), WorldMapFrameScrollFrame.maxX))
			WorldMapFrameScrollFrame:SetVerticalScroll(min(max(0, curV), WorldMapFrameScrollFrame.maxY))
			curScale = maxZoom
		end
		lastArrowSize = nil
		Magnify_UpdatePinScales(curScale, true)
	end

	if Magnify_UpdateCoordsVisibility then
		Magnify_UpdateCoordsVisibility()
	end
	if Magnify_UpdateZoomIndicator then
		Magnify_UpdateZoomIndicator()
	end
end

function Magnify_CenterOnPlayer(resetIfCentered)
	if not WorldMapFrameScrollFrame or not WorldMapDetailFrame then return false end
	if not WorldMapFrameScrollFrame.zoomedIn then return false end

	local px, py = GetPlayerMapPosition('player')
	if not px or not py or (px == 0 and py == 0) then
		return false
	end

	local scale = WorldMapDetailFrame:GetScale()
	Magnify_UpdateScrollBounds(scale)

	local targetX = px * WorldMapDetailFrame:GetWidth()
	local targetY = py * WorldMapDetailFrame:GetHeight()
	local viewW = WorldMapFrameScrollFrame:GetWidth() / scale
	local viewH = WorldMapFrameScrollFrame:GetHeight() / scale

	local scrollH = min(max(0, targetX - viewW * 0.5), WorldMapFrameScrollFrame.maxX)
	local scrollV = min(max(0, targetY - viewH * 0.5), WorldMapFrameScrollFrame.maxY)

	if resetIfCentered then
		local curH = -WorldMapFrameScrollFrame:GetHorizontalScroll()
		local curV = WorldMapFrameScrollFrame:GetVerticalScroll()
		if abs(curH - scrollH) < 2 and abs(curV - scrollV) < 2 then
			Magnify_ResetZoom()
			return true
		end
	end

	WorldMapFrameScrollFrame:SetHorizontalScroll(-scrollH)
	WorldMapFrameScrollFrame:SetVerticalScroll(scrollV)
	return true
end

function Magnify_ResetZoom()
	if not WorldMapDetailFrame or not WorldMapFrameScrollFrame then return end
	WorldMapDetailFrame:SetScale(MAGNIFY_MIN_ZOOM)

	WorldMapFrameScrollFrame:SetHorizontalScroll(0)
	WorldMapFrameScrollFrame:SetVerticalScroll(0)

	WorldMapFrameScrollFrame.maxX = 0
	WorldMapFrameScrollFrame.maxY = 0
	WorldMapFrameScrollFrame.zoomedIn = false
	WorldMapFrameScrollFrame.panning = false

	lastArrowSize = nil
	Magnify_UpdatePinScales(MAGNIFY_MIN_ZOOM, false)
	if Magnify_UpdateZoomIndicator then
		Magnify_UpdateZoomIndicator()
	end
end

function WorldMapFrameScrollFrame_OnMouseDown()
	if arg1 == 'LeftButton' and this.zoomedIn then
		this.panning = true

		local x, y = GetCursorPosition()

		this.cursorX = x
		this.cursorY = y
		this.x = this:GetHorizontalScroll()
		this.y = this:GetVerticalScroll()
		this.moved = false
	elseif arg1 == 'MiddleButton' then
		if IsAltKeyDown() then
			Magnify_ResetZoom()
		elseif this.zoomedIn then
			if not Magnify_CenterOnPlayer(true) then
				Magnify_ResetZoom()
			end
		end
	end
end

function WorldMapFrameScrollFrame_OnMouseUp()
	this.panning = false

	if arg1 == 'MiddleButton' then
		this.moved = false
		return
	end

	if not this.moved then
		local prevCont = GetCurrentMapContinent()
		local prevZone = GetCurrentMapZone()

		if WorldMapButton_OnClick then
			WorldMapButton_OnClick(arg1)
		end

		if GetCurrentMapContinent() ~= prevCont or GetCurrentMapZone() ~= prevZone then
			Magnify_ResetZoom()
		end
	end

	this.moved = false
end

function WorldMapFrameScrollFrame_OnMouseWheel()
	local oldScrollH = this:GetHorizontalScroll()
	local oldScrollV = this:GetVerticalScroll()

	local oldScale = WorldMapDetailFrame:GetScale()
	local step = MAGNIFY_ZOOM_STEP * (IsShiftKeyDown() and 2 or 1)
	local maxZoom = max(MAGNIFY_MIN_ZOOM, MAGNIFY_MAX_ZOOM)

	local newScale = oldScale + arg1 * step
	newScale = max(MAGNIFY_MIN_ZOOM, newScale)
	newScale = min(maxZoom, newScale)

	if abs(newScale - oldScale) < 0.0001 then
		return
	end

	local cursorX, cursorY = GetCursorPosition()
	local effScale = this:GetEffectiveScale()
	cursorX = cursorX / effScale
	cursorY = cursorY / effScale

	local frameX = cursorX - this:GetLeft()
	local frameY = this:GetTop() - cursorY

	WorldMapDetailFrame:SetScale(newScale)
	Magnify_UpdateScrollBounds(newScale)

	local centerX = -oldScrollH + frameX / oldScale
	local centerY = oldScrollV + frameY / oldScale
	local newScrollH = centerX - frameX / newScale
	local newScrollV = centerY - frameY / newScale

	newScrollH = min(max(0, newScrollH), this.maxX)
	newScrollV = min(max(0, newScrollV), this.maxY)

	this:SetHorizontalScroll(-newScrollH)
	this:SetVerticalScroll(newScrollV)

	Magnify_UpdatePinScales(newScale, false)
	if Magnify_UpdateZoomIndicator then
		Magnify_UpdateZoomIndicator()
	end
end

local function WorldMapFrameScrollFrame_OnPan(cursorX, cursorY)
	local scale = WorldMapDetailFrame:GetEffectiveScale()
	local dX = (WorldMapFrameScrollFrame.cursorX - cursorX) / scale
	local dY = (cursorY - WorldMapFrameScrollFrame.cursorY) / scale

	if abs(dX) >= 1 or abs(dY) >= 1 then
		WorldMapFrameScrollFrame.moved = true

		local maxX = WorldMapFrameScrollFrame.maxX or 0
		local maxY = WorldMapFrameScrollFrame.maxY or 0

		local x = max(0, dX - WorldMapFrameScrollFrame.x)
		x = min(x, maxX)
		WorldMapFrameScrollFrame:SetHorizontalScroll(-x)

		local y = max(0, dY + WorldMapFrameScrollFrame.y)
		y = min(y, maxY)
		WorldMapFrameScrollFrame:SetVerticalScroll(y)
	end
end

local WorldMapButton_OldOnUpdate = WorldMapButton:GetScript('OnUpdate')
local function WorldMapButton_OnUpdate()
	if WorldMapButton_OldOnUpdate then
		WorldMapButton_OldOnUpdate()
	end

	-- handle panning regardless of whether player has a position on the current map
	if WorldMapFrameScrollFrame.panning then
		WorldMapFrameScrollFrame_OnPan(GetCursorPosition())
	end

	-- reposition player indicator
	local x, y = GetPlayerMapPosition('player')

	if not x or not y or (x == 0 and y == 0) then
		if WorldMapPlayer.Icon and WorldMapPlayer.Icon:IsShown() then
			WorldMapPlayer.Icon:Hide()
		end
	else
		if WorldMapPlayer.Icon and not WorldMapPlayer.Icon:IsShown() then
			WorldMapPlayer.Icon:Show()
		end

		local px = x * this:GetWidth()
		local py = -y * this:GetHeight()
		if px ~= lastPlayerX or py ~= lastPlayerY then
			lastPlayerX = px
			lastPlayerY = py
			WorldMapPlayer:SetPoint('CENTER', this, 'TOPLEFT', px, py)
		end

		-- scale arrow inversely to map zoom so it doesn't grow when zoomed in
		local mapScale = WorldMapDetailFrame:GetScale()
		local baseSize = 24 * (Magnify_Settings['arrow_scale'] or 1)
		local scaledSize = baseSize / mapScale
		if not lastArrowSize or abs(scaledSize - lastArrowSize) > 0.01 then
			lastArrowSize = scaledSize
			WorldMapPlayer.Icon:SetWidth(scaledSize)
			WorldMapPlayer.Icon:SetHeight(scaledSize)
		end

		-- rotate arrow texture only when facing changes
		-- credit: https://wowwiki-archive.fandom.com/wiki/SetTexCoord_Transformations
		if WorldMapPlayerModel then
			local r = WorldMapPlayerModel:GetFacing()
			if r and r ~= lastFacing then
				lastFacing = r
				local LRx, LRy = 0.5 + cos(r + PI_025) / SQRT2, 0.5 + sin(r + PI_025) / SQRT2
				local LLx, LLy = 0.5 + cos(r + PI_075) / SQRT2, 0.5 + sin(r + PI_075) / SQRT2
				local ULx, ULy = 0.5 + cos(r + PI_125) / SQRT2, 0.5 + sin(r + PI_125) / SQRT2
				local URx, URy = 0.5 + cos(r - PI_025) / SQRT2, 0.5 + sin(r - PI_025) / SQRT2
				WorldMapPlayer.Icon:SetTexCoord(ULx, ULy, LLx, LLy, URx, URy, LRx, LRy)
			end
		end
	end
end

local function WorldMapPlayer_OnUpdate()
	this.Elapsed = this.Elapsed + arg1

	if this.Elapsed > MAGNIFY_PLAYER_FLASH_INTERVAL then
		this.Elapsed = 0

		if this.Flashes < MAGNIFY_PLAYER_FLASH_COUNT then
			this.Flashes = this.Flashes + 1

			if this:GetAlpha() == 1 then
				this:SetAlpha(0)
			else
				this:SetAlpha(1)
			end
		else
			this.Flashes = 0
			this:SetAlpha(1)
			this:SetScript('OnUpdate', nil)
		end
	end
end

local WorldMapFrame_OldOnShow = WorldMapFrame:GetScript('OnShow')
local function WorldMapFrame_OnShow()
	if WorldMapFrame_OldOnShow then
		WorldMapFrame_OldOnShow()
	end

	lastPlayerX = nil
	lastPlayerY = nil
	lastFacing = nil
	lastArrowSize = nil
	lastMapContinent = GetCurrentMapContinent()
	lastMapZone = GetCurrentMapZone()

	WorldMapPlayer.Flashes = 0
	WorldMapPlayer.Elapsed = 0
	WorldMapPlayer:SetAlpha(1)

	if Magnify_Settings and Magnify_Settings['arrow_flash'] then
		WorldMapPlayer:SetScript('OnUpdate', WorldMapPlayer_OnUpdate)
	else
		WorldMapPlayer:SetScript('OnUpdate', nil)
	end

	Magnify_UpdatePinScales(WorldMapDetailFrame:GetScale(), false)
	if Magnify_UpdateZoomIndicator then
		Magnify_UpdateZoomIndicator()
	end
end

local WorldMapFrame_OldOnHide = WorldMapFrame:GetScript('OnHide')
local function WorldMapFrame_OnHide()
	if WorldMapFrame_OldOnHide then
		WorldMapFrame_OldOnHide()
	end

	WorldMapFrameScrollFrame.panning = false
	WorldMapFrameScrollFrame.moved = false

	WorldMapPlayer.Flashes = 0
	WorldMapPlayer.Elapsed = 0
	WorldMapPlayer:SetAlpha(1)
	WorldMapPlayer:SetScript('OnUpdate', nil)

	if Magnify_Settings and Magnify_Settings['zoom_reset'] then
		Magnify_ResetZoom()
	end
end

local function HandleEvent()
	if event == 'WORLD_MAP_UPDATE' then
		if WorldMapFrame:IsShown() then
			local cont = GetCurrentMapContinent()
			local zone = GetCurrentMapZone()
			if lastMapContinent ~= nil and (cont ~= lastMapContinent or zone ~= lastMapZone) then
				lastMapContinent = cont
				lastMapZone = zone
				if WorldMapFrameScrollFrame and WorldMapFrameScrollFrame.zoomedIn then
					Magnify_ResetZoom()
				end
			else
				lastMapContinent = cont
				lastMapZone = zone
			end
		end
		return
	end

	-- VARIABLES_LOADED
	Magnify_EnsureSettings()
	MAGNIFY_MAX_ZOOM = Magnify_Settings['max_zoom']
	MAGNIFY_ZOOM_STEP = Magnify_Settings['zoom_step']

	if WORLDMAP_WINDOWED then
		if WORLDMAP_WINDOWED == 1 then
			if WorldMapFrame_Minimize then
				WorldMapFrame_Minimize()
			end
		else
			if WorldMapFrame_Maximize then
				WorldMapFrame_Maximize()
			end
		end
	end

	-- adjust map zone text position
	WorldMapFrameAreaFrame:SetParent(WorldMapFrame)
	WorldMapFrameAreaFrame:ClearAllPoints()
	WorldMapFrameAreaFrame:SetPoint('TOP', WorldMapFrame, 0, -60)
	WorldMapFrameAreaFrame:SetFrameStrata('FULLSCREEN_DIALOG')

	WorldMapButton:SetParent(WorldMapDetailFrame)
	WorldMapButton:SetFrameLevel(0)

	-- hide player indicator and ping model
	-- credit: https://github.com/Road-block/Cartographer
	local children = { WorldMapFrame:GetChildren() }
	for _, v in ipairs(children) do
		if v:GetFrameType() == 'Model' and not v:GetName() then
			v:SetScript('OnShow', function() this:Hide() end)
			v:Hide()
			WorldMapPlayerModel = v
			break
		end
	end

	if WorldMapPing then
		WorldMapPing.Show = function() return end
		WorldMapPing:SetModelScale(0)
	end

	-- replace player indicator model with a better solution
	local size = 24 * (Magnify_Settings['arrow_scale'] or 1)

	if not WorldMapPlayer.Icon then
		WorldMapPlayer.Icon = WorldMapPlayer:CreateTexture('WorldMapPlayerIcon', 'ARTWORK')
		WorldMapPlayer.Icon:SetPoint('CENTER', WorldMapPlayer)
		WorldMapPlayer.Icon:SetTexture('Interface\\AddOns\\Magnify\\assets\\WorldMapArrow')
		WorldMapPlayer.Icon:SetTexCoord(0, 0, 1, 1)
	end
	WorldMapPlayer.Icon:SetWidth(size)
	WorldMapPlayer.Icon:SetHeight(size)

	WorldMapPlayer.Flashes = 0
	WorldMapPlayer.Elapsed = 0

	-- override scripts
	WorldMapButton:SetScript('OnUpdate', WorldMapButton_OnUpdate)
	WorldMapFrame:SetScript('OnShow', WorldMapFrame_OnShow)
	WorldMapFrame:SetScript('OnHide', WorldMapFrame_OnHide)

	this:UnregisterEvent('VARIABLES_LOADED')
	this:RegisterEvent('WORLD_MAP_UPDATE')
end

local handler = CreateFrame('Frame')
handler:RegisterEvent('VARIABLES_LOADED')
handler:SetScript('OnEvent', HandleEvent)
