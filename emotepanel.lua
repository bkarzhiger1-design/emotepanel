local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local AvatarEditorService = game:GetService("AvatarEditorService")
local HttpService = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")
local CoreGui = game:GetService("CoreGui")

local localPlayer = Players.LocalPlayer
local camera = workspace.CurrentCamera
local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local function uiScale(px)
	local viewHeight = (camera and camera.ViewportSize.Y) or 1080
	local mult = isMobile and 1.85 or 1.2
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

-- Startup notification
pcall(function()
	StarterGui:SetCore("SendNotification", {
		Title = "Boost Hub",
		Text = "Emote Panel loaded.",
		Duration = 4
	})
end)

-- State & persistence
local Config = {
	Speed = 1,
	StopOnMove = true,
	ActiveTab = "Catalog",
	SortIndex = 1
}

local SAVE_FILE = "BoostHub_SavedEmotes.json"
local savedEmotes = {}

local function readSavedEmotes()
	pcall(function()
		if isfile and readfile and isfile(SAVE_FILE) then
			local decoded = HttpService:JSONDecode(readfile(SAVE_FILE))
			if type(decoded) == "table" then
				savedEmotes = decoded
			end
		end
	end)
end

local function writeSavedEmotes()
	pcall(function()
		if writefile then
			writefile(SAVE_FILE, HttpService:JSONEncode(savedEmotes))
		end
	end)
end

readSavedEmotes()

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
	if ok and type(objects) == "table" and #objects > 0 and objects[1]:IsA("Animation") then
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

	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
	local track = animator:LoadAnimation(anim)
	track.Priority = Enum.AnimationPriority.Action4
	track.Looped = true

	for _, runningTrack in ipairs(animator:GetPlayingAnimationTracks()) do
		if runningTrack.Priority ~= Enum.AnimationPriority.Action4 then
			runningTrack:Stop(0.1)
		end
	end

	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		anchorPos = root.Position
	end

	track:Play(0.1, 1, Config.Speed)
	activeTrack = track
end

moveWatcher = RunService.RenderStepped:Connect(function()
	if not Config.StopOnMove or not activeTrack or not activeTrack.IsPlaying then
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

-- Palette (slate + cyan accent)
local Palette = {
	WindowBg = Color3.fromRGB(16, 19, 26),
	HeaderBg = Color3.fromRGB(22, 27, 36),
	CardBg = Color3.fromRGB(26, 32, 43),
	ControlBg = Color3.fromRGB(34, 42, 56),
	Border = Color3.fromRGB(48, 60, 78),
	Accent = Color3.fromRGB(46, 168, 214),
	Success = Color3.fromRGB(42, 158, 112),
	Danger = Color3.fromRGB(196, 64, 76),
	TextMain = Color3.fromRGB(236, 242, 248),
	TextMuted = Color3.fromRGB(154, 168, 186)
}

-- Root GUI setup
local parentGui = CoreGui
local hubGui = Instance.new("ScreenGui")
hubGui.Name = "BoostHubEmotePanel"
hubGui.ResetOnSpawn = false
hubGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
hubGui.DisplayOrder = 950
hubGui.Parent = parentGui

local clickSfx = Instance.new("Sound")
clickSfx.SoundId = "rbxassetid://876939830"
clickSfx.Volume = 0.6
clickSfx.Parent = hubGui

local function playClick()
	pcall(function()
		clickSfx:Play()
	end)
end

-- Main window
local panel = Instance.new("Frame")
panel.Name = "MainPanel"
panel.Size = UDim2.new(0, uiScale(360), 0.82, 0)
panel.Position = UDim2.new(0.5, -uiScale(180), 0.09, 0)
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
header.Size = UDim2.new(1, 0, 0, uiScale(42))
header.BackgroundColor3 = Palette.HeaderBg
header.BorderSizePixel = 0
header.Parent = panel
applyRadius(header, 10)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(0.6, 0, 1, 0)
titleLabel.Position = UDim2.new(0, uiScale(12), 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Boost Hub"
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.TextColor3 = Palette.TextMain
titleLabel.TextScaled = true
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = header

local accentBar = Instance.new("Frame")
accentBar.Size = UDim2.new(0, uiScale(28), 0, uiScale(3))
accentBar.Position = UDim2.new(0, uiScale(12), 1, -uiScale(5))
accentBar.BackgroundColor3 = Palette.Accent
accentBar.BorderSizePixel = 0
accentBar.Parent = header
applyRadius(accentBar, 2)

local hideBtn = Instance.new("TextButton")
hideBtn.Size = UDim2.new(0, uiScale(32), 0, uiScale(26))
hideBtn.Position = UDim2.new(1, -uiScale(74), 0.5, -uiScale(13))
hideBtn.BackgroundColor3 = Palette.ControlBg
hideBtn.Text = "_"
hideBtn.Font = Enum.Font.GothamBold
hideBtn.TextColor3 = Palette.TextMain
hideBtn.TextScaled = true
hideBtn.Parent = header
applyRadius(hideBtn, 6)

local exitBtn = Instance.new("TextButton")
exitBtn.Size = UDim2.new(0, uiScale(32), 0, uiScale(26))
exitBtn.Position = UDim2.new(1, -uiScale(38), 0.5, -uiScale(13))
exitBtn.BackgroundColor3 = Palette.Danger
exitBtn.Text = "X"
exitBtn.Font = Enum.Font.GothamBold
exitBtn.TextColor3 = Palette.TextMain
exitBtn.TextScaled = true
exitBtn.Parent = header
applyRadius(exitBtn, 6)

-- Navigation bar
local navBar = Instance.new("Frame")
navBar.Size = UDim2.new(1, -uiScale(16), 0, uiScale(30))
navBar.Position = UDim2.new(0, uiScale(8), 0, uiScale(48))
navBar.BackgroundColor3 = Palette.HeaderBg
navBar.BorderSizePixel = 0
navBar.Parent = panel
applyRadius(navBar, 7)

local catalogTab = Instance.new("TextButton")
catalogTab.Size = UDim2.new(0.5, -uiScale(4), 1, -uiScale(4))
catalogTab.Position = UDim2.new(0, uiScale(2), 0, uiScale(2))
catalogTab.BackgroundColor3 = Palette.Accent
catalogTab.Text = "Emote Catalog"
catalogTab.Font = Enum.Font.GothamBold
catalogTab.TextColor3 = Palette.TextMain
catalogTab.TextScaled = true
catalogTab.Parent = navBar
applyRadius(catalogTab, 6)

local savedTab = Instance.new("TextButton")
savedTab.Size = UDim2.new(0.5, -uiScale(4), 1, -uiScale(4))
savedTab.Position = UDim2.new(0.5, uiScale(2), 0, uiScale(2))
savedTab.BackgroundColor3 = Palette.HeaderBg
savedTab.Text = "Saved"
savedTab.Font = Enum.Font.GothamBold
savedTab.TextColor3 = Palette.TextMuted
savedTab.TextScaled = true
savedTab.Parent = navBar
applyRadius(savedTab, 6)

-- Views
local bodyArea = Instance.new("Frame")
bodyArea.Size = UDim2.new(1, -uiScale(16), 1, -uiScale(86))
bodyArea.Position = UDim2.new(0, uiScale(8), 0, uiScale(82))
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

-- Top controls row (Search + Sort + StopOnMove + Speed)
local filterRow = Instance.new("Frame")
filterRow.Size = UDim2.new(1, 0, 0, uiScale(30))
filterRow.BackgroundTransparency = 1
filterRow.Parent = catalogView

local searchInput = Instance.new("TextBox")
searchInput.Size = UDim2.new(0.38, 0, 1, 0)
searchInput.BackgroundColor3 = Palette.CardBg
searchInput.PlaceholderText = "Find emote..."
searchInput.PlaceholderColor3 = Palette.TextMuted
searchInput.Text = ""
searchInput.TextColor3 = Palette.TextMain
searchInput.Font = Enum.Font.Gotham
searchInput.TextScaled = true
searchInput.ClearTextOnFocus = false
searchInput.Parent = filterRow
applyRadius(searchInput, 6)
applyStroke(searchInput, Palette.Border, 1)

local sortCycleBtn = Instance.new("TextButton")
sortCycleBtn.Size = UDim2.new(0.27, -uiScale(4), 1, 0)
sortCycleBtn.Position = UDim2.new(0.39, 0, 0, 0)
sortCycleBtn.BackgroundColor3 = Palette.ControlBg
sortCycleBtn.Text = "Sort: Best"
sortCycleBtn.Font = Enum.Font.GothamBold
sortCycleBtn.TextColor3 = Palette.TextMain
sortCycleBtn.TextScaled = true
sortCycleBtn.Parent = filterRow
applyRadius(sortCycleBtn, 6)

local moveStopBtn = Instance.new("TextButton")
moveStopBtn.Size = UDim2.new(0.20, -uiScale(4), 1, 0)
moveStopBtn.Position = UDim2.new(0.66, 0, 0, 0)
moveStopBtn.BackgroundColor3 = Palette.Success
moveStopBtn.Text = "AutoStop: ON"
moveStopBtn.Font = Enum.Font.GothamBold
moveStopBtn.TextColor3 = Palette.TextMain
moveStopBtn.TextScaled = true
moveStopBtn.Parent = filterRow
applyRadius(moveStopBtn, 6)

local speedInput = Instance.new("TextBox")
speedInput.Size = UDim2.new(0.14, 0, 1, 0)
speedInput.Position = UDim2.new(0.86, 0, 0, 0)
speedInput.BackgroundColor3 = Palette.CardBg
speedInput.Text = "1.0x"
speedInput.Font = Enum.Font.GothamBold
speedInput.TextColor3 = Palette.Accent
speedInput.TextScaled = true
speedInput.ClearTextOnFocus = false
speedInput.Parent = filterRow
applyRadius(speedInput, 6)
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
	{ Label = "Latest", SortType = Enum.CatalogSortType.RecentlyCreated, Shuffle = false },
	{ Label = "Top Favs", SortType = safeSortEnum("MostFavorited", "Favorited"), Shuffle = false },
	{ Label = "High Price", SortType = Enum.CatalogSortType.PriceHighToLow, Shuffle = false },
	{ Label = "Mix", SortType = Enum.CatalogSortType.Relevance, Shuffle = true }
}

local runCatalogQuery -- Forward declaration

sortCycleBtn.MouseButton1Click:Connect(function()
	playClick()
	Config.SortIndex = (Config.SortIndex % #SortOptions) + 1
	local opt = SortOptions[Config.SortIndex]
	sortCycleBtn.Text = "Sort: " .. opt.Label
	if runCatalogQuery then
		runCatalogQuery(searchInput.Text)
	end
end)

moveStopBtn.MouseButton1Click:Connect(function()
	playClick()
	Config.StopOnMove = not Config.StopOnMove
	moveStopBtn.Text = Config.StopOnMove and "AutoStop: ON" or "AutoStop: OFF"
	moveStopBtn.BackgroundColor3 = Config.StopOnMove and Palette.Success or Palette.Danger
end)

speedInput.FocusLost:Connect(function()
	local numeric = tonumber(string.match(speedInput.Text, "%d+%.?%d*"))
	if numeric then
		Config.Speed = math.clamp(numeric, 0.1, 5)
		if activeTrack and activeTrack.IsPlaying then
			activeTrack:AdjustSpeed(Config.Speed)
		end
	end
	speedInput.Text = string.format("%.1fx", Config.Speed)
end)

-- Grid containers
local function createEmoteGrid(parent, heightOffsetTop, heightOffsetBottom)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, 0, 1, -(heightOffsetTop + heightOffsetBottom))
	scroll.Position = UDim2.new(0, 0, 0, heightOffsetTop)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness = 3
	scroll.ScrollBarImageColor3 = Palette.Accent
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.Parent = parent

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.48, 0, 0, uiScale(116))
	grid.CellPadding = UDim2.new(0.03, 0, 0, uiScale(8))
	grid.FillDirectionMaxCells = 2
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = scroll

	return scroll, grid
end

local catalogScroll, catalogGrid = createEmoteGrid(catalogView, uiScale(36), uiScale(36))
local savedScroll, savedGrid = createEmoteGrid(savedView, 0, 0)

-- Pagination bar
local pagerRow = Instance.new("Frame")
pagerRow.Size = UDim2.new(1, 0, 0, uiScale(28))
pagerRow.Position = UDim2.new(0, 0, 1, -uiScale(28))
pagerRow.BackgroundTransparency = 1
pagerRow.Parent = catalogView

local prevPageBtn = Instance.new("TextButton")
prevPageBtn.Size = UDim2.new(0.28, 0, 1, 0)
prevPageBtn.BackgroundColor3 = Palette.ControlBg
prevPageBtn.Text = "Prev"
prevPageBtn.Font = Enum.Font.GothamBold
prevPageBtn.TextColor3 = Palette.TextMain
prevPageBtn.TextScaled = true
prevPageBtn.Parent = pagerRow
applyRadius(prevPageBtn, 6)

local pageCounter = Instance.new("TextLabel")
pageCounter.Size = UDim2.new(0.44, 0, 1, 0)
pageCounter.Position = UDim2.new(0.28, 0, 0, 0)
pageCounter.BackgroundTransparency = 1
pageCounter.Text = "Page 1"
pageCounter.Font = Enum.Font.GothamBold
pageCounter.TextColor3 = Palette.TextMuted
pageCounter.TextScaled = true
pageCounter.Parent = pagerRow

local nextPageBtn = Instance.new("TextButton")
nextPageBtn.Size = UDim2.new(0.28, 0, 1, 0)
nextPageBtn.Position = UDim2.new(0.72, 0, 0, 0)
nextPageBtn.BackgroundColor3 = Palette.ControlBg
nextPageBtn.Text = "Next"
nextPageBtn.Font = Enum.Font.GothamBold
nextPageBtn.TextColor3 = Palette.TextMain
nextPageBtn.TextScaled = true
nextPageBtn.Parent = pagerRow
applyRadius(nextPageBtn, 6)

-- Emote card builder
local refreshSavedList -- Forward declaration

local function buildEmoteTile(item, savedMode, orderIndex)
	local assetId = item.AssetId or item.Id
	local displayTitle = item.Name or "Emote"

	local tile = Instance.new("Frame")
	tile.Name = "EmoteTile"
	tile.LayoutOrder = orderIndex or 1
	tile.BackgroundColor3 = Palette.CardBg
	tile.BorderSizePixel = 0
	applyRadius(tile, 8)
	applyStroke(tile, Palette.Border, 1)

	local thumb = Instance.new("ImageLabel")
	thumb.Size = UDim2.new(0, uiScale(52), 0, uiScale(52))
	thumb.Position = UDim2.new(0, uiScale(8), 0, uiScale(8))
	thumb.BackgroundColor3 = Palette.HeaderBg
	thumb.ScaleType = Enum.ScaleType.Fit
	thumb.Parent = tile
	applyRadius(thumb, 6)
	pcall(function()
		thumb.Image = "rbxthumb://type=Asset&id=" .. tostring(assetId) .. "&w=150&h=150"
	end)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -uiScale(70), 0, uiScale(48))
	label.Position = UDim2.new(0, uiScale(66), 0, uiScale(10))
	label.BackgroundTransparency = 1
	label.Text = displayTitle
	label.TextColor3 = Palette.TextMain
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = tile

	local playBtn = Instance.new("TextButton")
	playBtn.Size = UDim2.new(0.47, -uiScale(6), 0, uiScale(28))
	playBtn.Position = UDim2.new(0, uiScale(6), 1, -uiScale(34))
	playBtn.BackgroundColor3 = Palette.Accent
	playBtn.Text = "Play"
	playBtn.Font = Enum.Font.GothamBold
	playBtn.TextColor3 = Palette.TextMain
	playBtn.TextScaled = true
	playBtn.Parent = tile
	applyRadius(playBtn, 6)

	playBtn.MouseButton1Click:Connect(function()
		playClick()
		playEmote(assetId)
	end)

	local actionBtn = Instance.new("TextButton")
	actionBtn.Size = UDim2.new(0.47, -uiScale(6), 0, uiScale(28))
	actionBtn.Position = UDim2.new(0.5, uiScale(2), 1, -uiScale(34))
	actionBtn.Font = Enum.Font.GothamBold
	actionBtn.TextColor3 = Palette.TextMain
	actionBtn.TextScaled = true
	actionBtn.Parent = tile
	applyRadius(actionBtn, 6)

	if savedMode then
		actionBtn.BackgroundColor3 = Palette.Danger
		actionBtn.Text = "Remove"
		actionBtn.MouseButton1Click:Connect(function()
			playClick()
			for idx, entry in ipairs(savedEmotes) do
				if tostring(entry.Id) == tostring(assetId) then
					table.remove(savedEmotes, idx)
					break
				end
			end
			writeSavedEmotes()
			if refreshSavedList then
				refreshSavedList()
			end
		end)
	else
		actionBtn.BackgroundColor3 = Palette.ControlBg
		actionBtn.Text = "Save"
		actionBtn.MouseButton1Click:Connect(function()
			playClick()
			for _, entry in ipairs(savedEmotes) do
				if tostring(entry.Id) == tostring(assetId) then
					actionBtn.Text = "Saved"
					task.delay(0.6, function()
						if actionBtn and actionBtn.Parent then
							actionBtn.Text = "Save"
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
			writeSavedEmotes()
			actionBtn.Text = "Saved!"
			task.delay(0.6, function()
				if actionBtn and actionBtn.Parent then
					actionBtn.Text = "Save"
				end
			end)
		end)
	end

	return tile
end

-- Catalog fetch & pagination
local activeKeyword = ""
local activePages = nil
local currentPage = 1
local busyFetching = false
local seenTitles = {}
local debounceTask = nil

local function requestCatalogPages(keyword)
	local opt = SortOptions[Config.SortIndex]
	local params = CatalogSearchParams.new()
	params.SearchKeyword = keyword or ""
	params.AssetTypes = { Enum.AvatarAssetType.EmoteAnimation }
	params.SortType = opt.SortType
	params.Limit = 30

	local ok, pages = pcall(function()
		return AvatarEditorService:SearchCatalog(params)
	end)
	return ok and pages or nil
end

local function renderCatalogPage(pages)
	if busyFetching or not pages then
		return
	end
	busyFetching = true

	for _, child in ipairs(catalogScroll:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	local ok, items = pcall(function()
		return pages:GetCurrentPage()
	end)

	if ok and type(items) == "table" and #items > 0 then
		local opt = SortOptions[Config.SortIndex]
		if opt.Shuffle then
			for i = #items, 2, -1 do
				local pick = math.random(i)
				items[i], items[pick] = items[pick], items[i]
			end
		end

		local inserted = 0
		for _, item in ipairs(items) do
			local titleKey = string.lower(tostring(item.Name or ""))
			if titleKey ~= "" and not seenTitles[titleKey] then
				seenTitles[titleKey] = true
				inserted += 1
				local card = buildEmoteTile(item, false, inserted)
				card.Parent = catalogScroll
			end
		end

		if inserted == 0 and not pages.IsFinished then
			pcall(function()
				pages:AdvanceToNextPageAsync()
			end)
			currentPage += 1
			busyFetching = false
			renderCatalogPage(pages)
			return
		end
	end

	catalogScroll.CanvasSize = UDim2.new(0, 0, 0, catalogGrid.AbsoluteContentSize.Y + uiScale(12))
	pageCounter.Text = "Page " .. tostring(currentPage)
	prevPageBtn.Visible = currentPage > 1
	nextPageBtn.Visible = not pages.IsFinished
	busyFetching = false
end

runCatalogQuery = function(keyword)
	activeKeyword = keyword or ""
	currentPage = 1
	seenTitles = {}
	activePages = requestCatalogPages(activeKeyword)
	renderCatalogPage(activePages)
end

searchInput:GetPropertyChangedSignal("Text"):Connect(function()
	if debounceTask then
		task.cancel(debounceTask)
	end
	debounceTask = task.delay(0.5, function()
		runCatalogQuery(searchInput.Text)
	end)
end)

nextPageBtn.MouseButton1Click:Connect(function()
	playClick()
	if activePages and not activePages.IsFinished then
		pcall(function()
			activePages:AdvanceToNextPageAsync()
		end)
		currentPage += 1
		renderCatalogPage(activePages)
	end
end)

prevPageBtn.MouseButton1Click:Connect(function()
	playClick()
	if activePages and currentPage > 1 then
		currentPage -= 1
		local rebuilt = requestCatalogPages(activeKeyword)
		if rebuilt then
			for _ = 2, currentPage do
				if not rebuilt.IsFinished then
					pcall(function()
						rebuilt:AdvanceToNextPageAsync()
					end)
				end
			end
			activePages = rebuilt
			renderCatalogPage(activePages)
		end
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
	savedScroll.CanvasSize = UDim2.new(0, 0, 0, savedGrid.AbsoluteContentSize.Y + uiScale(12))
end

local function setTab(tabName)
	Config.ActiveTab = tabName
	local isCatalog = tabName == "Catalog"
	catalogView.Visible = isCatalog
	savedView.Visible = not isCatalog

	catalogTab.BackgroundColor3 = isCatalog and Palette.Accent or Palette.HeaderBg
	catalogTab.TextColor3 = isCatalog and Palette.TextMain or Palette.TextMuted

	savedTab.BackgroundColor3 = (not isCatalog) and Palette.Accent or Palette.HeaderBg
	savedTab.TextColor3 = (not isCatalog) and Palette.TextMain or Palette.TextMuted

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
confirmModal.BackgroundTransparency = 0.45
confirmModal.Visible = false
confirmModal.ZIndex = 20
confirmModal.Parent = panel
applyRadius(confirmModal, 10)

local modalCard = Instance.new("Frame")
modalCard.Size = UDim2.new(0.82, 0, 0, uiScale(110))
modalCard.Position = UDim2.new(0.09, 0, 0.5, -uiScale(55))
modalCard.BackgroundColor3 = Palette.HeaderBg
modalCard.ZIndex = 21
modalCard.Parent = confirmModal
applyRadius(modalCard, 8)
applyStroke(modalCard, Palette.Border, 1)

local modalTitle = Instance.new("TextLabel")
modalTitle.Size = UDim2.new(1, -uiScale(16), 0, uiScale(42))
modalTitle.Position = UDim2.new(0, uiScale(8), 0, uiScale(10))
modalTitle.BackgroundTransparency = 1
modalTitle.Text = "Close Boost Hub?"
modalTitle.Font = Enum.Font.GothamBold
modalTitle.TextColor3 = Palette.TextMain
modalTitle.TextScaled = true
modalTitle.ZIndex = 22
modalTitle.Parent = modalCard

local confirmYes = Instance.new("TextButton")
confirmYes.Size = UDim2.new(0.42, 0, 0, uiScale(32))
confirmYes.Position = UDim2.new(0.06, 0, 1, -uiScale(44))
confirmYes.BackgroundColor3 = Palette.Danger
confirmYes.Text = "Close"
confirmYes.Font = Enum.Font.GothamBold
confirmYes.TextColor3 = Palette.TextMain
confirmYes.TextScaled = true
confirmYes.ZIndex = 22
confirmYes.Parent = modalCard
applyRadius(confirmYes, 6)

local confirmNo = Instance.new("TextButton")
confirmNo.Size = UDim2.new(0.42, 0, 0, uiScale(32))
confirmNo.Position = UDim2.new(0.52, 0, 1, -uiScale(44))
confirmNo.BackgroundColor3 = Palette.ControlBg
confirmNo.Text = "Cancel"
confirmNo.Font = Enum.Font.GothamBold
confirmNo.TextColor3 = Palette.TextMain
confirmNo.TextScaled = true
confirmNo.ZIndex = 22
confirmNo.Parent = modalCard
applyRadius(confirmNo, 6)

-- Floating reopen chip
local reopenChip = Instance.new("TextButton")
reopenChip.Name = "BoostHubChip"
reopenChip.Size = UDim2.new(0, uiScale(52), 0, uiScale(52))
reopenChip.Position = UDim2.new(0, uiScale(16), 0.5, 0)
reopenChip.AnchorPoint = Vector2.new(0, 0.5)
reopenChip.BackgroundColor3 = Palette.HeaderBg
reopenChip.Text = "BH"
reopenChip.Font = Enum.Font.GothamBlack
reopenChip.TextColor3 = Palette.Accent
reopenChip.TextScaled = true
reopenChip.ZIndex = 30
reopenChip.Parent = hubGui
applyRadius(reopenChip, uiScale(26))
applyStroke(reopenChip, Palette.Accent, 2)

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
