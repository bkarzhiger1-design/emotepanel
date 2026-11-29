local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local AvatarEditorService = game:GetService("AvatarEditorService")
local HttpService = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")
local CoreGui = game:GetService("CoreGui")

local localPlayer = Players.LocalPlayer or Players:GetPropertyChangedSignal("LocalPlayer"):Wait() and Players.LocalPlayer
local camera = workspace.CurrentCamera
local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local function uiScale(px)
	local cam = workspace.CurrentCamera or camera
	local viewHeight = (cam and cam.ViewportSize.Y) or 1080
	local mult = isMobile and 1.75 or 1.15
	return math.floor(px * (viewHeight / 1080) * mult)
end

local function applyRadius(inst, px)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, px)
	corner.Parent = inst
	return corner
end

local function applyStroke(inst, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness or 1
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = inst
	return stroke
end

-- Safe executor & API helpers (prevents "attempt to call a nil value")
local function safeNotify(title, text, duration)
	if StarterGui then
		pcall(function()
			StarterGui:SetCore("SendNotification", {
				Title = title,
				Text = text,
				Duration = duration or 4
			})
		end)
	end
end

local function safeReadFile(path)
	if type(isfile) == "function" and type(readfile) == "function" then
		local ok, data = pcall(function()
			if isfile(path) then
				return readfile(path)
			end
			return nil
		end)
		if ok then
			return data
		end
	end
	return nil
end

local function safeWriteFile(path, content)
	if type(writefile) == "function" then
		pcall(writefile, path, content)
	end
end

local function getGuiParent()
	if type(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then
			return hui
		end
	end
	local okCore, core = pcall(function()
		return CoreGui
	end)
	if okCore and core then
		return core
	end
	return localPlayer:WaitForChild("PlayerGui")
end

safeNotify("Boost Hub", "Emote Panel loaded.", 4)

-- State & persistence
local Config = {
	Speed = 1,
	StopOnMove = true,
	ActiveTab = "Catalog",
	SortIndex = 1
}

local SAVE_FILE = "BoostHub_SavedEmotes.json"
local savedEmotes = {}

local function loadSavedEmotes()
	local raw = safeReadFile(SAVE_FILE)
	if type(raw) == "string" and raw ~= "" then
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if ok and type(decoded) == "table" then
			savedEmotes = decoded
		end
	end
end

local function persistSavedEmotes()
	local ok, encoded = pcall(function()
		return HttpService:JSONEncode(savedEmotes)
	end)
	if ok and type(encoded) == "string" then
		safeWriteFile(SAVE_FILE, encoded)
	end
end

loadSavedEmotes()

-- Character & animation controller
local character = localPlayer.Character or localPlayer.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local anchorPos = (character.PrimaryPart and character.PrimaryPart.Position) or Vector3.zero

local activeTrack = nil
local moveWatcher = nil

local function stopActiveEmote()
	if activeTrack then
		pcall(function()
			activeTrack:Stop(0.1)
			activeTrack:Destroy()
		end)
		activeTrack = nil
	end
end

local function bindCharacter(newChar)
	character = newChar
	humanoid = newChar:WaitForChild("Humanoid")
	local root = newChar:WaitForChild("HumanoidRootPart", 5)
	anchorPos = root and root.Position or Vector3.zero
	activeTrack = nil
end

localPlayer.CharacterAdded:Connect(bindCharacter)

local function resolveAnimationId(rawId)
	local idStr = tostring(rawId)
	local ok, objects = pcall(function()
		return game:GetObjects("rbxassetid://" .. idStr)
	end)
	if ok and type(objects) == "table" and #objects > 0 and objects[1] and objects[1]:IsA("Animation") then
		if objects[1].AnimationId ~= "" then
			return objects[1].AnimationId
		end
	end
	return "rbxassetid://" .. idStr
end

local function playEmote(assetId)
	if not humanoid or not humanoid.Parent then
		return
	end
	stopActiveEmote()

	local anim = Instance.new("Animation")
	anim.AnimationId = resolveAnimationId(assetId)

	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end

	local okLoad, track = pcall(function()
		return animator:LoadAnimation(anim)
	end)
	if not okLoad or not track then
		return
	end

	track.Priority = Enum.AnimationPriority.Action4
	track.Looped = true

	pcall(function()
		for _, runningTrack in ipairs(animator:GetPlayingAnimationTracks()) do
			if runningTrack.Priority ~= Enum.AnimationPriority.Action4 then
				runningTrack:Stop(0.1)
			end
		end
	end)

	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		anchorPos = root.Position
	end

	pcall(function()
		track:Play(0.1, 1, Config.Speed)
	end)
	activeTrack = track
end

moveWatcher = RunService.RenderStepped:Connect(function()
	if not Config.StopOnMove or not activeTrack then
		return
	end
	local isPlaying = false
	pcall(function()
		isPlaying = activeTrack.IsPlaying
	end)
	if not isPlaying then
		return
	end

	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end

	local moved = (root.Position - anchorPos).Magnitude > 0.12
	local jumping = humanoid and humanoid:GetState() == Enum.HumanoidStateType.Jumping
	if moved or jumping then
		stopActiveEmote()
	end
end)

-- Monochrome luxury palette (pure black, obsidian, hairline white)
local Palette = {
	WindowBg = Color3.fromRGB(10, 10, 12),
	HeaderBg = Color3.fromRGB(16, 16, 19),
	CardBg = Color3.fromRGB(20, 20, 24),
	ControlBg = Color3.fromRGB(28, 28, 33),
	Border = Color3.fromRGB(54, 54, 62),
	White = Color3.fromRGB(245, 245, 247),
	OffBlack = Color3.fromRGB(14, 14, 16),
	Muted = Color3.fromRGB(145, 145, 155),
	Subtle = Color3.fromRGB(92, 92, 102)
}

-- Root GUI setup
local hubGui = Instance.new("ScreenGui")
hubGui.Name = "BoostHubEmotePanel"
hubGui.ResetOnSpawn = false
hubGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
hubGui.DisplayOrder = 950
hubGui.Parent = getGuiParent()

local clickSfx = Instance.new("Sound")
clickSfx.SoundId = "rbxassetid://876939830"
clickSfx.Volume = 0.5
clickSfx.Parent = hubGui

local function playClick()
	pcall(function()
		clickSfx:Play()
	end)
end

-- Compact main window
local panel = Instance.new("Frame")
panel.Name = "MainPanel"
panel.Size = UDim2.new(0, uiScale(300), 0, uiScale(400))
panel.Position = UDim2.new(0.5, -uiScale(150), 0.5, -uiScale(200))
panel.BackgroundColor3 = Palette.WindowBg
panel.BorderSizePixel = 0
panel.Active = true
panel.Draggable = true
panel.Parent = hubGui
applyRadius(panel, 10)
applyStroke(panel, Palette.Border, 1)

-- Header
local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, uiScale(38))
header.BackgroundColor3 = Palette.HeaderBg
header.BorderSizePixel = 0
header.Parent = panel
applyRadius(header, 10)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(0.62, 0, 1, 0)
titleLabel.Position = UDim2.new(0, uiScale(12), 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "BOOST HUB"
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.TextColor3 = Palette.White
titleLabel.TextScaled = true
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = header

local underline = Instance.new("Frame")
underline.Size = UDim2.new(1, 0, 0, 1)
underline.Position = UDim2.new(0, 0, 1, -1)
underline.BackgroundColor3 = Palette.Border
underline.BorderSizePixel = 0
underline.Parent = header

local hideBtn = Instance.new("TextButton")
hideBtn.Size = UDim2.new(0, uiScale(26), 0, uiScale(22))
hideBtn.Position = UDim2.new(1, -uiScale(62), 0.5, -uiScale(11))
hideBtn.BackgroundColor3 = Palette.ControlBg
hideBtn.Text = "—"
hideBtn.Font = Enum.Font.GothamBold
hideBtn.TextColor3 = Palette.White
hideBtn.TextScaled = true
hideBtn.Parent = header
applyRadius(hideBtn, 5)
applyStroke(hideBtn, Palette.Border, 1)

local exitBtn = Instance.new("TextButton")
exitBtn.Size = UDim2.new(0, uiScale(26), 0, uiScale(22))
exitBtn.Position = UDim2.new(1, -uiScale(32), 0.5, -uiScale(11))
exitBtn.BackgroundColor3 = Palette.White
exitBtn.Text = "X"
exitBtn.Font = Enum.Font.GothamBlack
exitBtn.TextColor3 = Palette.OffBlack
exitBtn.TextScaled = true
exitBtn.Parent = header
applyRadius(exitBtn, 5)

-- Segmented navigation bar
local navBar = Instance.new("Frame")
navBar.Size = UDim2.new(1, -uiScale(16), 0, uiScale(26))
navBar.Position = UDim2.new(0, uiScale(8), 0, uiScale(44))
navBar.BackgroundColor3 = Palette.HeaderBg
navBar.BorderSizePixel = 0
navBar.Parent = panel
applyRadius(navBar, 6)
applyStroke(navBar, Palette.Border, 1)

local catalogTab = Instance.new("TextButton")
catalogTab.Size = UDim2.new(0.5, -uiScale(3), 1, -uiScale(4))
catalogTab.Position = UDim2.new(0, uiScale(2), 0, uiScale(2))
catalogTab.BackgroundColor3 = Palette.White
catalogTab.Text = "CATALOG"
catalogTab.Font = Enum.Font.GothamBold
catalogTab.TextColor3 = Palette.OffBlack
catalogTab.TextScaled = true
catalogTab.Parent = navBar
applyRadius(catalogTab, 5)

local savedTab = Instance.new("TextButton")
savedTab.Size = UDim2.new(0.5, -uiScale(3), 1, -uiScale(4))
savedTab.Position = UDim2.new(0.5, uiScale(1), 0, uiScale(2))
savedTab.BackgroundColor3 = Palette.HeaderBg
savedTab.Text = "SAVED"
savedTab.Font = Enum.Font.GothamBold
savedTab.TextColor3 = Palette.Muted
savedTab.TextScaled = true
savedTab.Parent = navBar
applyRadius(savedTab, 5)

-- Views container
local bodyArea = Instance.new("Frame")
bodyArea.Size = UDim2.new(1, -uiScale(16), 1, -uiScale(78))
bodyArea.Position = UDim2.new(0, uiScale(8), 0, uiScale(74))
bodyArea.BackgroundTransparency = 1
bodyArea.Parent = panel

local catalogView = Instance.new("Frame")
catalogView.Size = UDim2.new(1, 0, 1, 0)
catalogView.BackgroundTransparency = 1
catalogView.Parent = bodyArea

local savedView = Instance.new("Frame")
savedView.Size = UDim2.new(1, 0, 1, 0)
savedView.BackgroundTransparency = 1
savedView.Visible = false
savedView.Parent = bodyArea

-- Top controls row
local filterRow = Instance.new("Frame")
filterRow.Size = UDim2.new(1, 0, 0, uiScale(26))
filterRow.BackgroundTransparency = 1
filterRow.Parent = catalogView

local searchInput = Instance.new("TextBox")
searchInput.Size = UDim2.new(0.37, 0, 1, 0)
searchInput.BackgroundColor3 = Palette.CardBg
searchInput.PlaceholderText = "Search..."
searchInput.PlaceholderColor3 = Palette.Subtle
searchInput.Text = ""
searchInput.TextColor3 = Palette.White
searchInput.Font = Enum.Font.Gotham
searchInput.TextScaled = true
searchInput.ClearTextOnFocus = false
searchInput.Parent = filterRow
applyRadius(searchInput, 5)
applyStroke(searchInput, Palette.Border, 1)

local sortCycleBtn = Instance.new("TextButton")
sortCycleBtn.Size = UDim2.new(0.27, -uiScale(3), 1, 0)
sortCycleBtn.Position = UDim2.new(0.38, 0, 0, 0)
sortCycleBtn.BackgroundColor3 = Palette.ControlBg
sortCycleBtn.Text = "Best"
sortCycleBtn.Font = Enum.Font.GothamBold
sortCycleBtn.TextColor3 = Palette.White
sortCycleBtn.TextScaled = true
sortCycleBtn.Parent = filterRow
applyRadius(sortCycleBtn, 5)
applyStroke(sortCycleBtn, Palette.Border, 1)

local moveStopBtn = Instance.new("TextButton")
moveStopBtn.Size = UDim2.new(0.21, -uiScale(3), 1, 0)
moveStopBtn.Position = UDim2.new(0.65, 0, 0, 0)
moveStopBtn.BackgroundColor3 = Palette.White
moveStopBtn.Text = "Stop: ON"
moveStopBtn.Font = Enum.Font.GothamBold
moveStopBtn.TextColor3 = Palette.OffBlack
moveStopBtn.TextScaled = true
moveStopBtn.Parent = filterRow
applyRadius(moveStopBtn, 5)

local speedInput = Instance.new("TextBox")
speedInput.Size = UDim2.new(0.14, 0, 1, 0)
speedInput.Position = UDim2.new(0.86, 0, 0, 0)
speedInput.BackgroundColor3 = Palette.CardBg
speedInput.Text = "1.0x"
speedInput.Font = Enum.Font.GothamBold
speedInput.TextColor3 = Palette.White
speedInput.TextScaled = true
speedInput.ClearTextOnFocus = false
speedInput.Parent = filterRow
applyRadius(speedInput, 5)
applyStroke(speedInput, Palette.Border, 1)

-- Sort modes
local function safeSortEnum(primaryName, fallbackName)
	local ok, val = pcall(function()
		return Enum.CatalogSortType[primaryName]
	end)
	if ok and val then
		return val
	end
	if fallbackName then
		ok, val = pcall(function()
			return Enum.CatalogSortType[fallbackName]
		end)
		if ok and val then
			return val
		end
	end
	return Enum.CatalogSortType.Relevance
end

local SortOptions = {
	{ Label = "Best", SortType = Enum.CatalogSortType.Relevance, Shuffle = false },
	{ Label = "Top Sold", SortType = safeSortEnum("MostSales", "Bestselling"), Shuffle = false },
	{ Label = "Newest", SortType = Enum.CatalogSortType.RecentlyCreated, Shuffle = false },
	{ Label = "Top Favs", SortType = safeSortEnum("MostFavorited", "Favorited"), Shuffle = false },
	{ Label = "High Price", SortType = Enum.CatalogSortType.PriceHighToLow, Shuffle = false },
	{ Label = "Mix", SortType = Enum.CatalogSortType.Relevance, Shuffle = true }
}

local runCatalogQuery

sortCycleBtn.MouseButton1Click:Connect(function()
	playClick()
	Config.SortIndex = (Config.SortIndex % #SortOptions) + 1
	local opt = SortOptions[Config.SortIndex]
	sortCycleBtn.Text = opt.Label
	if runCatalogQuery then
		runCatalogQuery(searchInput.Text)
	end
end)

moveStopBtn.MouseButton1Click:Connect(function()
	playClick()
	Config.StopOnMove = not Config.StopOnMove
	moveStopBtn.Text = Config.StopOnMove and "Stop: ON" or "Stop: OFF"
	moveStopBtn.BackgroundColor3 = Config.StopOnMove and Palette.White or Palette.ControlBg
	moveStopBtn.TextColor3 = Config.StopOnMove and Palette.OffBlack or Palette.Muted
end)

speedInput.FocusLost:Connect(function()
	local numeric = tonumber(string.match(speedInput.Text, "%d+%.?%d*"))
	if numeric then
		Config.Speed = math.clamp(numeric, 0.1, 5)
		if activeTrack then
			pcall(function()
				if activeTrack.IsPlaying then
					activeTrack:AdjustSpeed(Config.Speed)
				end
			end)
		end
	end
	speedInput.Text = string.format("%.1fx", Config.Speed)
end)

-- Grid containers
local function createEmoteGrid(parent, topOffset, bottomOffset)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, 0, 1, -(topOffset + bottomOffset))
	scroll.Position = UDim2.new(0, 0, 0, topOffset)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness = 2
	scroll.ScrollBarImageColor3 = Palette.White
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.Parent = parent

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.48, 0, 0, uiScale(98))
	grid.CellPadding = UDim2.new(0.03, 0, 0, uiScale(6))
	grid.FillDirectionMaxCells = 2
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = scroll

	return scroll, grid
end

local catalogScroll, catalogGrid = createEmoteGrid(catalogView, uiScale(32), uiScale(30))
local savedScroll, savedGrid = createEmoteGrid(savedView, 0, 0)

-- Pagination bar
local pagerRow = Instance.new("Frame")
pagerRow.Size = UDim2.new(1, 0, 0, uiScale(24))
pagerRow.Position = UDim2.new(0, 0, 1, -uiScale(24))
pagerRow.BackgroundTransparency = 1
pagerRow.Parent = catalogView

local prevPageBtn = Instance.new("TextButton")
prevPageBtn.Size = UDim2.new(0.28, 0, 1, 0)
prevPageBtn.BackgroundColor3 = Palette.ControlBg
prevPageBtn.Text = "< PREV"
prevPageBtn.Font = Enum.Font.GothamBold
prevPageBtn.TextColor3 = Palette.White
prevPageBtn.TextScaled = true
prevPageBtn.Visible = false
prevPageBtn.Parent = pagerRow
applyRadius(prevPageBtn, 5)
applyStroke(prevPageBtn, Palette.Border, 1)

local pageCounter = Instance.new("TextLabel")
pageCounter.Size = UDim2.new(0.44, 0, 1, 0)
pageCounter.Position = UDim2.new(0.28, 0, 0, 0)
pageCounter.BackgroundTransparency = 1
pageCounter.Text = "PAGE 1"
pageCounter.Font = Enum.Font.GothamBold
pageCounter.TextColor3 = Palette.Muted
pageCounter.TextScaled = true
pageCounter.Parent = pagerRow

local nextPageBtn = Instance.new("TextButton")
nextPageBtn.Size = UDim2.new(0.28, 0, 1, 0)
nextPageBtn.Position = UDim2.new(0.72, 0, 0, 0)
nextPageBtn.BackgroundColor3 = Palette.ControlBg
nextPageBtn.Text = "NEXT >"
nextPageBtn.Font = Enum.Font.GothamBold
nextPageBtn.TextColor3 = Palette.White
nextPageBtn.TextScaled = true
nextPageBtn.Visible = false
nextPageBtn.Parent = pagerRow
applyRadius(nextPageBtn, 5)
applyStroke(nextPageBtn, Palette.Border, 1)

-- Emote tile builder
local refreshSavedList

local function buildEmoteTile(item, savedMode, orderIndex)
	local assetId = item.AssetId or item.Id
	local displayTitle = item.Name or "Emote"

	local tile = Instance.new("Frame")
	tile.Name = "EmoteTile"
	tile.LayoutOrder = orderIndex or 1
	tile.BackgroundColor3 = Palette.CardBg
	tile.BorderSizePixel = 0
	applyRadius(tile, 7)
	applyStroke(tile, Palette.Border, 1)

	local thumb = Instance.new("ImageLabel")
	thumb.Size = UDim2.new(0, uiScale(44), 0, uiScale(44))
	thumb.Position = UDim2.new(0, uiScale(6), 0, uiScale(6))
	thumb.BackgroundColor3 = Palette.OffBlack
	thumb.ScaleType = Enum.ScaleType.Fit
	thumb.Parent = tile
	applyRadius(thumb, 5)
	pcall(function()
		thumb.Image = "rbxthumb://type=Asset&id=" .. tostring(assetId) .. "&w=150&h=150"
	end)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -uiScale(58), 0, uiScale(42))
	label.Position = UDim2.new(0, uiScale(54), 0, uiScale(7))
	label.BackgroundTransparency = 1
	label.Text = displayTitle
	label.TextColor3 = Palette.White
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = tile

	local playBtn = Instance.new("TextButton")
	playBtn.Size = UDim2.new(0.47, -uiScale(5), 0, uiScale(24))
	playBtn.Position = UDim2.new(0, uiScale(5), 1, -uiScale(29))
	playBtn.BackgroundColor3 = Palette.White
	playBtn.Text = "PLAY"
	playBtn.Font = Enum.Font.GothamBlack
	playBtn.TextColor3 = Palette.OffBlack
	playBtn.TextScaled = true
	playBtn.Parent = tile
	applyRadius(playBtn, 5)

	playBtn.MouseButton1Click:Connect(function()
		playClick()
		playEmote(assetId)
	end)

	local actionBtn = Instance.new("TextButton")
	actionBtn.Size = UDim2.new(0.47, -uiScale(5), 0, uiScale(24))
	actionBtn.Position = UDim2.new(0.5, uiScale(2), 1, -uiScale(29))
	actionBtn.BackgroundColor3 = Palette.ControlBg
	actionBtn.Font = Enum.Font.GothamBold
	actionBtn.TextColor3 = Palette.White
	actionBtn.TextScaled = true
	actionBtn.Parent = tile
	applyRadius(actionBtn, 5)
	applyStroke(actionBtn, Palette.Border, 1)

	if savedMode then
		actionBtn.Text = "DEL"
		actionBtn.MouseButton1Click:Connect(function()
			playClick()
			for idx, entry in ipairs(savedEmotes) do
				if tostring(entry.Id) == tostring(assetId) then
					table.remove(savedEmotes, idx)
					break
				end
			end
			persistSavedEmotes()
			if refreshSavedList then
				refreshSavedList()
			end
		end)
	else
		actionBtn.Text = "SAVE"
		actionBtn.MouseButton1Click:Connect(function()
			playClick()
			for _, entry in ipairs(savedEmotes) do
				if tostring(entry.Id) == tostring(assetId) then
					actionBtn.Text = "SAVED"
					task.delay(0.6, function()
						if actionBtn and actionBtn.Parent then
							actionBtn.Text = "SAVE"
						end
					end)
					return
				end
			end
			table.insert(savedEmotes, {
				Id = assetId,
				AssetId = assetId,
				Name = displayTitle
			})
			persistSavedEmotes()
			actionBtn.Text = "SAVED"
			task.delay(0.6, function()
				if actionBtn and actionBtn.Parent then
					actionBtn.Text = "SAVE"
				end
			end)
		end)
	end

	return tile
end

-- Catalog fetch & pagination (with exact page history + nil guards)
local activeKeyword = ""
local activePages = nil
local currentPage = 1
local busyFetching = false
local pageHistory = {}
local debounceTask = nil

local function requestCatalogPages(keyword)
	local opt = SortOptions[Config.SortIndex]
	local ok, pages = pcall(function()
		local params = CatalogSearchParams.new()
		params.SearchKeyword = keyword or ""
		params.AssetTypes = { Enum.AvatarAssetType.EmoteAnimation }
		params.SortType = opt.SortType
		params.Limit = 30
		return AvatarEditorService:SearchCatalog(params)
	end)
	if ok and pages then
		return pages
	end
	return nil
end

local function renderItems(items)
	for _, child in ipairs(catalogScroll:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	local opt = SortOptions[Config.SortIndex]
	local list = {}
	for _, entry in ipairs(items) do
		table.insert(list, entry)
	end

	if opt.Shuffle then
		for i = #list, 2, -1 do
			local pick = math.random(i)
			list[i], list[pick] = list[pick], list[i]
		end
	end

	local seenOnPage = {}
	local inserted = 0
	for _, item in ipairs(list) do
		local titleKey = string.lower(tostring(item.Name or ""))
		if titleKey ~= "" and not seenOnPage[titleKey] then
			seenOnPage[titleKey] = true
			inserted += 1
			local card = buildEmoteTile(item, false, inserted)
			card.Parent = catalogScroll
		end
	end

	catalogScroll.CanvasSize = UDim2.new(0, 0, 0, catalogGrid.AbsoluteContentSize.Y + uiScale(10))
	pageCounter.Text = "PAGE " .. tostring(currentPage)
	prevPageBtn.Visible = currentPage > 1
	local hasMore = false
	if activePages then
		pcall(function()
			hasMore = not activePages.IsFinished
		end)
	end
	nextPageBtn.Visible = hasMore
end

local function loadCurrentCatalogPage()
	if busyFetching then
		return
	end
	if not activePages then
		renderItems({})
		return
	end

	busyFetching = true
	local ok, items = pcall(function()
		return activePages:GetCurrentPage()
	end)

	if ok and type(items) == "table" and #items > 0 then
		pageHistory[currentPage] = items
		renderItems(items)
	else
		renderItems({})
	end
	busyFetching = false
end

runCatalogQuery = function(keyword)
	activeKeyword = keyword or ""
	currentPage = 1
	pageHistory = {}
	activePages = requestCatalogPages(activeKeyword)
	loadCurrentCatalogPage()
end

searchInput:GetPropertyChangedSignal("Text"):Connect(function()
	if debounceTask then
		pcall(task.cancel, debounceTask)
	end
	debounceTask = task.delay(0.5, function()
		runCatalogQuery(searchInput.Text)
	end)
end)

nextPageBtn.MouseButton1Click:Connect(function()
	playClick()
	if busyFetching or not activePages then
		return
	end

	local targetPage = currentPage + 1
	if pageHistory[targetPage] then
		currentPage = targetPage
		renderItems(pageHistory[targetPage])
		return
	end

	local finished = true
	pcall(function()
		finished = activePages.IsFinished
	end)
	if finished then
		return
	end

	busyFetching = true
	local ok = pcall(function()
		activePages:AdvanceToNextPageAsync()
	end)
	busyFetching = false

	if ok then
		currentPage = targetPage
		loadCurrentCatalogPage()
	end
end)

prevPageBtn.MouseButton1Click:Connect(function()
	playClick()
	if busyFetching or currentPage <= 1 then
		return
	end
	local targetPage = currentPage - 1
	local cachedItems = pageHistory[targetPage]
	if cachedItems then
		currentPage = targetPage
		renderItems(cachedItems)
	end
end)

-- Saved tab rendering
refreshSavedList = function()
	for _, child in ipairs(savedScroll:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	for idx, entry in ipairs(savedEmotes) do
		local card = buildEmoteTile(entry, true, idx)
		card.Parent = savedScroll
	end
	savedScroll.CanvasSize = UDim2.new(0, 0, 0, savedGrid.AbsoluteContentSize.Y + uiScale(10))
end

local function setTab(tabName)
	Config.ActiveTab = tabName
	local isCatalog = tabName == "Catalog"
	catalogView.Visible = isCatalog
	savedView.Visible = not isCatalog

	catalogTab.BackgroundColor3 = isCatalog and Palette.White or Palette.HeaderBg
	catalogTab.TextColor3 = isCatalog and Palette.OffBlack or Palette.Muted

	savedTab.BackgroundColor3 = (not isCatalog) and Palette.White or Palette.HeaderBg
	savedTab.TextColor3 = (not isCatalog) and Palette.OffBlack or Palette.Muted

	if not isCatalog then
		refreshSavedList()
	end
end

catalogTab.MouseButton1Click:Connect(function()
	playClick()
	setTab("Catalog")
end)

savedTab.MouseButton1Click:Connect(function()
	playClick()
	setTab("Saved")
end)

-- Close confirmation modal
local confirmModal = Instance.new("Frame")
confirmModal.Size = UDim2.new(1, 0, 1, 0)
confirmModal.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
confirmModal.BackgroundTransparency = 0.35
confirmModal.Visible = false
confirmModal.ZIndex = 20
confirmModal.Parent = panel
applyRadius(confirmModal, 10)

local modalCard = Instance.new("Frame")
modalCard.Size = UDim2.new(0.8, 0, 0, uiScale(96))
modalCard.Position = UDim2.new(0.1, 0, 0.5, -uiScale(48))
modalCard.BackgroundColor3 = Palette.HeaderBg
modalCard.ZIndex = 21
modalCard.Parent = confirmModal
applyRadius(modalCard, 8)
applyStroke(modalCard, Palette.Border, 1)

local modalTitle = Instance.new("TextLabel")
modalTitle.Size = UDim2.new(1, -uiScale(16), 0, uiScale(36))
modalTitle.Position = UDim2.new(0, uiScale(8), 0, uiScale(8))
modalTitle.BackgroundTransparency = 1
modalTitle.Text = "Close Boost Hub?"
modalTitle.Font = Enum.Font.GothamBold
modalTitle.TextColor3 = Palette.White
modalTitle.TextScaled = true
modalTitle.ZIndex = 22
modalTitle.Parent = modalCard

local confirmYes = Instance.new("TextButton")
confirmYes.Size = UDim2.new(0.42, 0, 0, uiScale(28))
confirmYes.Position = UDim2.new(0.06, 0, 1, -uiScale(38))
confirmYes.BackgroundColor3 = Palette.White
confirmYes.Text = "CLOSE"
confirmYes.Font = Enum.Font.GothamBlack
confirmYes.TextColor3 = Palette.OffBlack
confirmYes.TextScaled = true
confirmYes.ZIndex = 22
confirmYes.Parent = modalCard
applyRadius(confirmYes, 5)

local confirmNo = Instance.new("TextButton")
confirmNo.Size = UDim2.new(0.42, 0, 0, uiScale(28))
confirmNo.Position = UDim2.new(0.52, 0, 1, -uiScale(38))
confirmNo.BackgroundColor3 = Palette.ControlBg
confirmNo.Text = "CANCEL"
confirmNo.Font = Enum.Font.GothamBold
confirmNo.TextColor3 = Palette.White
confirmNo.TextScaled = true
confirmNo.ZIndex = 22
confirmNo.Parent = modalCard
applyRadius(confirmNo, 5)
applyStroke(confirmNo, Palette.Border, 1)

-- Floating reopen button
local reopenChip = Instance.new("TextButton")
reopenChip.Name = "BoostHubChip"
reopenChip.Size = UDim2.new(0, uiScale(46), 0, uiScale(46))
reopenChip.Position = UDim2.new(0, uiScale(14), 0.5, 0)
reopenChip.AnchorPoint = Vector2.new(0, 0.5)
reopenChip.BackgroundColor3 = Palette.OffBlack
reopenChip.Text = "BH"
reopenChip.Font = Enum.Font.GothamBlack
reopenChip.TextColor3 = Palette.White
reopenChip.TextScaled = true
reopenChip.ZIndex = 30
reopenChip.Parent = hubGui
applyRadius(reopenChip, uiScale(23))
applyStroke(reopenChip, Palette.White, 1.5)

hideBtn.MouseButton1Click:Connect(function()
	playClick()
	panel.Visible = false
end)

exitBtn.MouseButton1Click:Connect(function()
	playClick()
	confirmModal.Visible = true
end)

confirmNo.MouseButton1Click:Connect(function()
	playClick()
	confirmModal.Visible = false
end)

confirmYes.MouseButton1Click:Connect(function()
	playClick()
	stopActiveEmote()
	if moveWatcher then
		moveWatcher:Disconnect()
		moveWatcher = nil
	end
	hubGui:Destroy()
end)

-- Drag + tap detection on reopen chip
local chipDragging = false
local chipDragMoved = false
local chipStartInput = nil
local chipStartPos = nil

reopenChip.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		chipDragging = true
		chipDragMoved = false
		chipStartInput = input.Position
		chipStartPos = reopenChip.Position
	end
end)

reopenChip.InputChanged:Connect(function(input)
	if chipDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - chipStartInput
		if delta.Magnitude > 6 then
			chipDragMoved = true
		end
		if chipDragMoved then
			reopenChip.Position = UDim2.new(
				chipStartPos.X.Scale,
				chipStartPos.X.Offset + delta.X,
				chipStartPos.Y.Scale,
				chipStartPos.Y.Offset + delta.Y
			)
		end
	end
end)

reopenChip.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if chipDragging and not chipDragMoved then
			playClick()
			panel.Visible = not panel.Visible
		end
		chipDragging = false
		chipStartInput = nil
	end
end)

-- Initial load
task.spawn(function()
	runCatalogQuery("")
end)
