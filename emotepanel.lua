-- Boost Hub | Compact Black & White Emote Panel (Mobile Compatible)

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local AvatarEditorService = game:GetService("AvatarEditorService")
local HttpService = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")
local CoreGui = game:GetService("CoreGui")

local localPlayer = Players.LocalPlayer
if not localPlayer then
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	localPlayer = Players.LocalPlayer
end

local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local function scalePx(px)
	local cam = workspace.CurrentCamera
	local viewportY = (cam and cam.ViewportSize.Y) or 1080
	local factor = isMobile and 1.55 or 1.05
	return math.max(1, math.floor(px * (viewportY / 1080) * factor))
end

local function roundCorner(obj, px)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, px)
	corner.Parent = obj
	return corner
end

local function addOutline(obj, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness or 1
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = obj
	return stroke
end

-- Safe executor helpers
local function hasFn(name)
	local ok, val = pcall(function()
		return _G and _G[name]
	end)
	if ok and type(val) == "function" then
		return val
	end
	local envFn = getfenv and getfenv()[name]
	if type(envFn) == "function" then
		return envFn
	end
	return nil
end

local function safeNotify(title, text, duration)
	if StarterGui then
		pcall(function()
			StarterGui:SetCore("SendNotification", {
				Title = tostring(title),
				Text = tostring(text),
				Duration = duration or 3
			})
		end)
	end
end

local function readSavedFile(fileName)
	local isFileFn = hasFn("isfile")
	local readFileFn = hasFn("readfile")
	if not isFileFn or not readFileFn then
		return nil
	end
	local ok, content = pcall(function()
		if isFileFn(fileName) then
			return readFileFn(fileName)
		end
		return nil
	end)
	return ok and content or nil
end

local function writeSavedFile(fileName, content)
	local writeFileFn = hasFn("writefile")
	if not writeFileFn then
		return
	end
	pcall(function()
		writeFileFn(fileName, tostring(content))
	end)
end

local function resolveGuiParent()
	local getHuiFn = hasFn("gethui")
	if getHuiFn then
		local ok, hui = pcall(getHuiFn)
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
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui") or localPlayer:WaitForChild("PlayerGui", 5)
	return playerGui
end

-- State & saved emotes
local Config = {
	Speed = 1,
	StopOnMove = true,
	SortIndex = 1
}

local SAVE_FILE = "BoostHub_Emotes_BW.json"
local savedEmotes = {}

do
	local raw = readSavedFile(SAVE_FILE)
	if type(raw) == "string" and raw ~= "" then
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if ok and type(decoded) == "table" then
			savedEmotes = decoded
		end
	end
end

local function saveEmotes()
	local ok, encoded = pcall(function()
		return HttpService:JSONEncode(savedEmotes)
	end)
	if ok and type(encoded) == "string" then
		writeSavedFile(SAVE_FILE, encoded)
	end
end

-- Character & animation playback
local character = localPlayer.Character or localPlayer.CharacterAdded:Wait()
local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 10)
local rootPart = character:FindFirstChild("HumanoidRootPart") or character:WaitForChild("HumanoidRootPart", 10)
local lastAnchorPos = rootPart and rootPart.Position or Vector3.zero

local currentTrack = nil
local moveConnection = nil

local function stopEmote()
	if currentTrack then
		pcall(function()
			currentTrack:Stop(0.1)
			currentTrack:Destroy()
		end)
		currentTrack = nil
	end
end

local function onCharacterLoaded(newChar)
	character = newChar
	humanoid = newChar:FindFirstChildOfClass("Humanoid") or newChar:WaitForChild("Humanoid", 10)
	rootPart = newChar:FindFirstChild("HumanoidRootPart") or newChar:WaitForChild("HumanoidRootPart", 10)
	lastAnchorPos = rootPart and rootPart.Position or Vector3.zero
	currentTrack = nil
end

localPlayer.CharacterAdded:Connect(onCharacterLoaded)

local function getAnimAssetId(assetId)
	local idStr = tostring(assetId)
	local ok, objs = pcall(function()
		return game:GetObjects("rbxassetid://" .. idStr)
	end)
	if ok and type(objs) == "table" and #objs > 0 and objs[1] and objs[1]:IsA("Animation") then
		if objs[1].AnimationId ~= "" then
			return objs[1].AnimationId
		end
	end
	return "rbxassetid://" .. idStr
end

local function playEmote(assetId)
	if not humanoid or not humanoid.Parent then
		return
	end
	stopEmote()

	local anim = Instance.new("Animation")
	anim.AnimationId = getAnimAssetId(assetId)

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
		for _, t in ipairs(animator:GetPlayingAnimationTracks()) do
			if t.Priority ~= Enum.AnimationPriority.Action4 then
				t:Stop(0.1)
			end
		end
	end)

	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if hrp then
		lastAnchorPos = hrp.Position
	end

	pcall(function()
		track:Play(0.1, 1, Config.Speed)
	end)
	currentTrack = track
end

moveConnection = RunService.RenderStepped:Connect(function()
	if not Config.StopOnMove or not currentTrack then
		return
	end
	local playing = false
	pcall(function()
		playing = currentTrack.IsPlaying
	end)
	if not playing then
		return
	end

	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end

	local moved = (hrp.Position - lastAnchorPos).Magnitude > 0.12
	local jumped = humanoid and humanoid:GetState() == Enum.HumanoidStateType.Jumping
	if moved or jumped then
		stopEmote()
	end
end)

-- Black & White Palette
local BW = {
	Bg = Color3.fromRGB(11, 11, 11),
	Panel = Color3.fromRGB(18, 18, 18),
	Card = Color3.fromRGB(24, 24, 24),
	Btn = Color3.fromRGB(34, 34, 34),
	Line = Color3.fromRGB(66, 66, 66),
	White = Color3.fromRGB(248, 248, 248),
	Black = Color3.fromRGB(12, 12, 12),
	Gray = Color3.fromRGB(150, 150, 150),
	Dim = Color3.fromRGB(95, 95, 95)
}

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "BoostHub_Emotes_BW"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 999
screenGui.Parent = resolveGuiParent()

local clickSound = Instance.new("Sound")
clickSound.SoundId = "rbxassetid://876939830"
clickSound.Volume = 0.5
clickSound.Parent = screenGui

local function tapSound()
	pcall(function()
		clickSound:Play()
	end)
end

-- Compact main window (not too big, fits mobile screens cleanly)
local winW = scalePx(276)
local winH = scalePx(356)

local window = Instance.new("Frame")
window.Name = "Window"
window.Size = UDim2.new(0, winW, 0, winH)
window.Position = UDim2.new(0.5, -math.floor(winW / 2), 0.5, -math.floor(winH / 2))
window.BackgroundColor3 = BW.Bg
window.BorderSizePixel = 0
window.Active = true
window.Draggable = true
window.Parent = screenGui
roundCorner(window, 10)
addOutline(window, BW.Line, 1)

-- Header bar
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, scalePx(34))
header.BackgroundColor3 = BW.Panel
header.BorderSizePixel = 0
header.Parent = window
roundCorner(header, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(0.62, 0, 1, 0)
title.Position = UDim2.new(0, scalePx(10), 0, 0)
title.BackgroundTransparency = 1
title.Text = "BOOST HUB"
title.Font = Enum.Font.GothamBlack
title.TextColor3 = BW.White
title.TextScaled = true
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, scalePx(24), 0, scalePx(20))
minBtn.Position = UDim2.new(1, -scalePx(54), 0.5, -scalePx(10))
minBtn.BackgroundColor3 = BW.Btn
minBtn.Text = "-"
minBtn.Font = Enum.Font.GothamBold
minBtn.TextColor3 = BW.White
minBtn.TextScaled = true
minBtn.Parent = header
roundCorner(minBtn, 5)
addOutline(minBtn, BW.Line, 1)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, scalePx(24), 0, scalePx(20))
closeBtn.Position = UDim2.new(1, -scalePx(27), 0.5, -scalePx(10))
closeBtn.BackgroundColor3 = BW.White
closeBtn.Text = "X"
closeBtn.Font = Enum.Font.GothamBlack
closeBtn.TextColor3 = BW.Black
closeBtn.TextScaled = true
closeBtn.Parent = header
roundCorner(closeBtn, 5)

-- Tab switch
local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -scalePx(12), 0, scalePx(24))
tabBar.Position = UDim2.new(0, scalePx(6), 0, scalePx(38))
tabBar.BackgroundColor3 = BW.Panel
tabBar.BorderSizePixel = 0
tabBar.Parent = window
roundCorner(tabBar, 6)
addOutline(tabBar, BW.Line, 1)

local catalogTabBtn = Instance.new("TextButton")
catalogTabBtn.Size = UDim2.new(0.5, -scalePx(2), 1, -scalePx(4))
catalogTabBtn.Position = UDim2.new(0, scalePx(2), 0, scalePx(2))
catalogTabBtn.BackgroundColor3 = BW.White
catalogTabBtn.Text = "CATALOG"
catalogTabBtn.Font = Enum.Font.GothamBold
catalogTabBtn.TextColor3 = BW.Black
catalogTabBtn.TextScaled = true
catalogTabBtn.Parent = tabBar
roundCorner(catalogTabBtn, 5)

local savedTabBtn = Instance.new("TextButton")
savedTabBtn.Size = UDim2.new(0.5, -scalePx(2), 1, -scalePx(4))
savedTabBtn.Position = UDim2.new(0.5, 0, 0, scalePx(2))
savedTabBtn.BackgroundColor3 = BW.Panel
savedTabBtn.Text = "SAVED"
savedTabBtn.Font = Enum.Font.GothamBold
savedTabBtn.TextColor3 = BW.Gray
savedTabBtn.TextScaled = true
savedTabBtn.Parent = tabBar
roundCorner(savedTabBtn, 5)

-- Content area
local contentHolder = Instance.new("Frame")
contentHolder.Size = UDim2.new(1, -scalePx(12), 1, -scalePx(68))
contentHolder.Position = UDim2.new(0, scalePx(6), 0, scalePx(66))
contentHolder.BackgroundTransparency = 1
contentHolder.Parent = window

local catalogPage = Instance.new("Frame")
catalogPage.Size = UDim2.new(1, 0, 1, 0)
catalogPage.BackgroundTransparency = 1
catalogPage.Parent = contentHolder

local savedPage = Instance.new("Frame")
savedPage.Size = UDim2.new(1, 0, 1, 0)
savedPage.BackgroundTransparency = 1
savedPage.Visible = false
savedPage.Parent = contentHolder

-- Controls row
local controls = Instance.new("Frame")
controls.Size = UDim2.new(1, 0, 0, scalePx(24))
controls.BackgroundTransparency = 1
controls.Parent = catalogPage

local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(0.36, 0, 1, 0)
searchBox.BackgroundColor3 = BW.Card
searchBox.PlaceholderText = "Search..."
searchBox.PlaceholderColor3 = BW.Dim
searchBox.Text = ""
searchBox.TextColor3 = BW.White
searchBox.Font = Enum.Font.Gotham
searchBox.TextScaled = true
searchBox.ClearTextOnFocus = false
searchBox.Parent = controls
roundCorner(searchBox, 5)
addOutline(searchBox, BW.Line, 1)

local sortBtn = Instance.new("TextButton")
sortBtn.Size = UDim2.new(0.27, -scalePx(3), 1, 0)
sortBtn.Position = UDim2.new(0.37, 0, 0, 0)
sortBtn.BackgroundColor3 = BW.Btn
sortBtn.Text = "Best"
sortBtn.Font = Enum.Font.GothamBold
sortBtn.TextColor3 = BW.White
sortBtn.TextScaled = true
sortBtn.Parent = controls
roundCorner(sortBtn, 5)
addOutline(sortBtn, BW.Line, 1)

local stopToggleBtn = Instance.new("TextButton")
stopToggleBtn.Size = UDim2.new(0.22, -scalePx(3), 1, 0)
stopToggleBtn.Position = UDim2.new(0.64, 0, 0, 0)
stopToggleBtn.BackgroundColor3 = BW.White
stopToggleBtn.Text = "Stop: ON"
stopToggleBtn.Font = Enum.Font.GothamBold
stopToggleBtn.TextColor3 = BW.Black
stopToggleBtn.TextScaled = true
stopToggleBtn.Parent = controls
roundCorner(stopToggleBtn, 5)

local speedBox = Instance.new("TextBox")
speedBox.Size = UDim2.new(0.14, 0, 1, 0)
speedBox.Position = UDim2.new(0.86, 0, 0, 0)
speedBox.BackgroundColor3 = BW.Card
speedBox.Text = "1.0x"
speedBox.Font = Enum.Font.GothamBold
speedBox.TextColor3 = BW.White
speedBox.TextScaled = true
speedBox.ClearTextOnFocus = false
speedBox.Parent = controls
roundCorner(speedBox, 5)
addOutline(speedBox, BW.Line, 1)

local function safeSortType(primary, fallback)
	local ok, val = pcall(function()
		return Enum.CatalogSortType[primary]
	end)
	if ok and val then
		return val
	end
	if fallback then
		ok, val = pcall(function()
			return Enum.CatalogSortType[fallback]
		end)
		if ok and val then
			return val
		end
	end
	return Enum.CatalogSortType.Relevance
end

local SortList = {
	{ Name = "Best", SortType = Enum.CatalogSortType.Relevance, Shuffle = false },
	{ Name = "Top Sold", SortType = safeSortType("MostSales", "Bestselling"), Shuffle = false },
	{ Name = "Newest", SortType = Enum.CatalogSortType.RecentlyCreated, Shuffle = false },
	{ Name = "Top Favs", SortType = safeSortType("MostFavorited", "Favorited"), Shuffle = false },
	{ Name = "High Price", SortType = Enum.CatalogSortType.PriceHighToLow, Shuffle = false },
	{ Name = "Mix", SortType = Enum.CatalogSortType.Relevance, Shuffle = true }
}

local runSearch

sortBtn.MouseButton1Click:Connect(function()
	tapSound()
	Config.SortIndex = (Config.SortIndex % #SortList) + 1
	local mode = SortList[Config.SortIndex]
	sortBtn.Text = mode.Name
	if runSearch then
		runSearch(searchBox.Text)
	end
end)

stopToggleBtn.MouseButton1Click:Connect(function()
	tapSound()
	Config.StopOnMove = not Config.StopOnMove
	stopToggleBtn.Text = Config.StopOnMove and "Stop: ON" or "Stop: OFF"
	stopToggleBtn.BackgroundColor3 = Config.StopOnMove and BW.White or BW.Btn
	stopToggleBtn.TextColor3 = Config.StopOnMove and BW.Black or BW.Gray
end)

speedBox.FocusLost:Connect(function()
	local num = tonumber(string.match(speedBox.Text, "%d+%.?%d*"))
	if num then
		Config.Speed = math.clamp(num, 0.1, 5)
		if currentTrack then
			pcall(function()
				if currentTrack.IsPlaying then
					currentTrack:AdjustSpeed(Config.Speed)
				end
			end)
		end
	end
	speedBox.Text = string.format("%.1fx", Config.Speed)
end)

-- Grids
local function makeGrid(parent, topPad, bottomPad)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, 0, 1, -(topPad + bottomPad))
	scroll.Position = UDim2.new(0, 0, 0, topPad)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness = 2
	scroll.ScrollBarImageColor3 = BW.White
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.Parent = parent

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.48, 0, 0, scalePx(88))
	grid.CellPadding = UDim2.new(0.03, 0, 0, scalePx(6))
	grid.FillDirectionMaxCells = 2
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = scroll

	return scroll, grid
end

local catalogScroll, catalogGrid = makeGrid(catalogPage, scalePx(28), scalePx(28))
local savedScroll, savedGrid = makeGrid(savedPage, 0, 0)

-- Pagination bar
local pager = Instance.new("Frame")
pager.Size = UDim2.new(1, 0, 0, scalePx(22))
pager.Position = UDim2.new(0, 0, 1, -scalePx(22))
pager.BackgroundTransparency = 1
pager.Parent = catalogPage

local prevBtn = Instance.new("TextButton")
prevBtn.Size = UDim2.new(0.28, 0, 1, 0)
prevBtn.BackgroundColor3 = BW.Btn
prevBtn.Text = "< PREV"
prevBtn.Font = Enum.Font.GothamBold
prevBtn.TextColor3 = BW.White
prevBtn.TextScaled = true
prevBtn.Visible = false
prevBtn.Parent = pager
roundCorner(prevBtn, 5)
addOutline(prevBtn, BW.Line, 1)

local pageText = Instance.new("TextLabel")
pageText.Size = UDim2.new(0.44, 0, 1, 0)
pageText.Position = UDim2.new(0.28, 0, 0, 0)
pageText.BackgroundTransparency = 1
pageText.Text = "PAGE 1"
pageText.Font = Enum.Font.GothamBold
pageText.TextColor3 = BW.Gray
pageText.TextScaled = true
pageText.Parent = pager

local nextBtn = Instance.new("TextButton")
nextBtn.Size = UDim2.new(0.28, 0, 1, 0)
nextBtn.Position = UDim2.new(0.72, 0, 0, 0)
nextBtn.BackgroundColor3 = BW.Btn
nextBtn.Text = "NEXT >"
nextBtn.Font = Enum.Font.GothamBold
nextBtn.TextColor3 = BW.White
nextBtn.TextScaled = true
nextBtn.Visible = false
nextBtn.Parent = pager
roundCorner(nextBtn, 5)
addOutline(nextBtn, BW.Line, 1)

-- Emote card
local rebuildSaved

local function makeEmoteCard(item, isSaved, orderNum)
	local assetId = item.AssetId or item.Id
	local emoteName = item.Name or "Emote"

	local card = Instance.new("Frame")
	card.Name = "Card"
	card.LayoutOrder = orderNum or 1
	card.BackgroundColor3 = BW.Card
	card.BorderSizePixel = 0
	roundCorner(card, 6)
	addOutline(card, BW.Line, 1)

	local thumb = Instance.new("ImageLabel")
	thumb.Size = UDim2.new(0, scalePx(38), 0, scalePx(38))
	thumb.Position = UDim2.new(0, scalePx(5), 0, scalePx(5))
	thumb.BackgroundColor3 = BW.Black
	thumb.ScaleType = Enum.ScaleType.Fit
	thumb.Parent = card
	roundCorner(thumb, 4)
	pcall(function()
		thumb.Image = "rbxthumb://type=Asset&id=" .. tostring(assetId) .. "&w=150&h=150"
	end)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -scalePx(50), 0, scalePx(38))
	label.Position = UDim2.new(0, scalePx(46), 0, scalePx(5))
	label.BackgroundTransparency = 1
	label.Text = emoteName
	label.TextColor3 = BW.White
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = card

	local playBtn = Instance.new("TextButton")
	playBtn.Size = UDim2.new(0.47, -scalePx(4), 0, scalePx(22))
	playBtn.Position = UDim2.new(0, scalePx(4), 1, -scalePx(26))
	playBtn.BackgroundColor3 = BW.White
	playBtn.Text = "PLAY"
	playBtn.Font = Enum.Font.GothamBlack
	playBtn.TextColor3 = BW.Black
	playBtn.TextScaled = true
	playBtn.Parent = card
	roundCorner(playBtn, 4)

	playBtn.MouseButton1Click:Connect(function()
		tapSound()
		playEmote(assetId)
	end)

	local sideBtn = Instance.new("TextButton")
	sideBtn.Size = UDim2.new(0.47, -scalePx(4), 0, scalePx(22))
	sideBtn.Position = UDim2.new(0.5, scalePx(2), 1, -scalePx(26))
	sideBtn.BackgroundColor3 = BW.Btn
	sideBtn.Font = Enum.Font.GothamBold
	sideBtn.TextColor3 = BW.White
	sideBtn.TextScaled = true
	sideBtn.Parent = card
	roundCorner(sideBtn, 4)
	addOutline(sideBtn, BW.Line, 1)

	if isSaved then
		sideBtn.Text = "DEL"
		sideBtn.MouseButton1Click:Connect(function()
			tapSound()
			for i, entry in ipairs(savedEmotes) do
				if tostring(entry.Id) == tostring(assetId) then
					table.remove(savedEmotes, i)
					break
				end
			end
			saveEmotes()
			if rebuildSaved then
				rebuildSaved()
			end
		end)
	else
		sideBtn.Text = "SAVE"
		sideBtn.MouseButton1Click:Connect(function()
			tapSound()
			for _, entry in ipairs(savedEmotes) do
				if tostring(entry.Id) == tostring(assetId) then
					sideBtn.Text = "SAVED"
					task.delay(0.5, function()
						if sideBtn and sideBtn.Parent then
							sideBtn.Text = "SAVE"
						end
					end)
					return
				end
			end
			table.insert(savedEmotes, {
				Id = assetId,
				AssetId = assetId,
				Name = emoteName
			})
			saveEmotes()
			sideBtn.Text = "SAVED"
			task.delay(0.5, function()
				if sideBtn and sideBtn.Parent then
					sideBtn.Text = "SAVE"
				end
			end)
		end)
	end

	return card
end

-- Catalog fetch & page history
local activeKeyword = ""
local activePages = nil
local currentPage = 1
local loadingPage = false
local pageCache = {}
local debounceThread = nil

local function fetchCatalogPages(keyword)
	local mode = SortList[Config.SortIndex]
	local ok, pages = pcall(function()
		local params = CatalogSearchParams.new()
		params.SearchKeyword = keyword or ""
		params.AssetTypes = { Enum.AvatarAssetType.EmoteAnimation }
		params.SortType = mode.SortType
		params.Limit = 30
		return AvatarEditorService:SearchCatalog(params)
	end)
	return ok and pages or nil
end

local function drawPageItems(items)
	for _, child in ipairs(catalogScroll:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	local mode = SortList[Config.SortIndex]
	local list = {}
	for _, entry in ipairs(items) do
		table.insert(list, entry)
	end

	if mode.Shuffle then
		for i = #list, 2, -1 do
			local j = math.random(i)
			list[i], list[j] = list[j], list[i]
		end
	end

	local seen = {}
	local count = 0
	for _, item in ipairs(list) do
		local key = string.lower(tostring(item.Name or ""))
		if key ~= "" and not seen[key] then
			seen[key] = true
			count += 1
			local card = makeEmoteCard(item, false, count)
			card.Parent = catalogScroll
		end
	end

	catalogScroll.CanvasSize = UDim2.new(0, 0, 0, catalogGrid.AbsoluteContentSize.Y + scalePx(8))
	pageText.Text = "PAGE " .. tostring(currentPage)
	prevBtn.Visible = currentPage > 1

	local hasNext = false
	if activePages then
		pcall(function()
			hasNext = not activePages.IsFinished
		end)
	end
	nextBtn.Visible = hasNext
end

local function loadPage()
	if loadingPage then
		return
	end
	if not activePages then
		drawPageItems({})
		return
	end

	loadingPage = true
	local ok, items = pcall(function()
		return activePages:GetCurrentPage()
	end)
	if ok and type(items) == "table" and #items > 0 then
		pageCache[currentPage] = items
		drawPageItems(items)
	else
		drawPageItems({})
	end
	loadingPage = false
end

runSearch = function(keyword)
	activeKeyword = keyword or ""
	currentPage = 1
	pageCache = {}
	activePages = fetchCatalogPages(activeKeyword)
	loadPage()
end

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	if debounceThread then
		pcall(task.cancel, debounceThread)
	end
	debounceThread = task.delay(0.5, function()
		runSearch(searchBox.Text)
	end)
end)

nextBtn.MouseButton1Click:Connect(function()
	tapSound()
	if loadingPage or not activePages then
		return
	end
	local target = currentPage + 1
	if pageCache[target] then
		currentPage = target
		drawPageItems(pageCache[target])
		return
	end

	local done = true
	pcall(function()
		done = activePages.IsFinished
	end)
	if done then
		return
	end

	loadingPage = true
	local ok = pcall(function()
		activePages:AdvanceToNextPageAsync()
	end)
	loadingPage = false

	if ok then
		currentPage = target
		loadPage()
	end
end)

prevBtn.MouseButton1Click:Connect(function()
	tapSound()
	if loadingPage or currentPage <= 1 then
		return
	end
	local target = currentPage - 1
	if pageCache[target] then
		currentPage = target
		drawPageItems(pageCache[target])
	end
end)

-- Saved tab
rebuildSaved = function()
	for _, child in ipairs(savedScroll:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	for i, entry in ipairs(savedEmotes) do
		local card = makeEmoteCard(entry, true, i)
		card.Parent = savedScroll
	end
	savedScroll.CanvasSize = UDim2.new(0, 0, 0, savedGrid.AbsoluteContentSize.Y + scalePx(8))
end

local function switchTab(tabName)
	local isCat = tabName == "Catalog"
	catalogPage.Visible = isCat
	savedPage.Visible = not isCat

	catalogTabBtn.BackgroundColor3 = isCat and BW.White or BW.Panel
	catalogTabBtn.TextColor3 = isCat and BW.Black or BW.Gray

	savedTabBtn.BackgroundColor3 = (not isCat) and BW.White or BW.Panel
	savedTabBtn.TextColor3 = (not isCat) and BW.Black or BW.Gray

	if not isCat then
		rebuildSaved()
	end
end

catalogTabBtn.MouseButton1Click:Connect(function()
	tapSound()
	switchTab("Catalog")
end)

savedTabBtn.MouseButton1Click:Connect(function()
	tapSound()
	switchTab("Saved")
end)

-- Close prompt
local closeOverlay = Instance.new("Frame")
closeOverlay.Size = UDim2.new(1, 0, 1, 0)
closeOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
closeOverlay.BackgroundTransparency = 0.4
closeOverlay.Visible = false
closeOverlay.ZIndex = 20
closeOverlay.Parent = window
roundCorner(closeOverlay, 10)

local closeBox = Instance.new("Frame")
closeBox.Size = UDim2.new(0.82, 0, 0, scalePx(86))
closeBox.Position = UDim2.new(0.09, 0, 0.5, -scalePx(43))
closeBox.BackgroundColor3 = BW.Panel
closeBox.ZIndex = 21
closeBox.Parent = closeOverlay
roundCorner(closeBox, 8)
addOutline(closeBox, BW.Line, 1)

local closeMsg = Instance.new("TextLabel")
closeMsg.Size = UDim2.new(1, -scalePx(12), 0, scalePx(32))
closeMsg.Position = UDim2.new(0, scalePx(6), 0, scalePx(8))
closeMsg.BackgroundTransparency = 1
closeMsg.Text = "Close Boost Hub?"
closeMsg.Font = Enum.Font.GothamBold
closeMsg.TextColor3 = BW.White
closeMsg.TextScaled = true
closeMsg.ZIndex = 22
closeMsg.Parent = closeBox

local yesClose = Instance.new("TextButton")
yesClose.Size = UDim2.new(0.42, 0, 0, scalePx(26))
yesClose.Position = UDim2.new(0.06, 0, 1, -scalePx(34))
yesClose.BackgroundColor3 = BW.White
yesClose.Text = "CLOSE"
yesClose.Font = Enum.Font.GothamBlack
yesClose.TextColor3 = BW.Black
yesClose.TextScaled = true
yesClose.ZIndex = 22
yesClose.Parent = closeBox
roundCorner(yesClose, 5)

local noClose = Instance.new("TextButton")
noClose.Size = UDim2.new(0.42, 0, 0, scalePx(26))
noClose.Position = UDim2.new(0.52, 0, 1, -scalePx(34))
noClose.BackgroundColor3 = BW.Btn
noClose.Text = "CANCEL"
noClose.Font = Enum.Font.GothamBold
noClose.TextColor3 = BW.White
noClose.TextScaled = true
noClose.ZIndex = 22
noClose.Parent = closeBox
roundCorner(noClose, 5)
addOutline(noClose, BW.Line, 1)

-- Draggable + tap mobile bubble
local bubbleSize = scalePx(42)
local bubble = Instance.new("TextButton")
bubble.Name = "BoostHubBubble"
bubble.Size = UDim2.new(0, bubbleSize, 0, bubbleSize)
bubble.Position = UDim2.new(0, scalePx(12), 0.5, 0)
bubble.AnchorPoint = Vector2.new(0, 0.5)
bubble.BackgroundColor3 = BW.Black
bubble.Text = "BH"
bubble.Font = Enum.Font.GothamBlack
bubble.TextColor3 = BW.White
bubble.TextScaled = true
bubble.ZIndex = 30
bubble.Parent = screenGui
roundCorner(bubble, math.floor(bubbleSize / 2))
addOutline(bubble, BW.White, 1.5)

minBtn.MouseButton1Click:Connect(function()
	tapSound()
	window.Visible = false
end)

closeBtn.MouseButton1Click:Connect(function()
	tapSound()
	closeOverlay.Visible = true
end)

noClose.MouseButton1Click:Connect(function()
	tapSound()
	closeOverlay.Visible = false
end)

yesClose.MouseButton1Click:Connect(function()
	tapSound()
	stopEmote()
	if moveConnection then
		moveConnection:Disconnect()
		moveConnection = nil
	end
	screenGui:Destroy()
end)

local dragActive = false
local dragMoved = false
local dragStartPos = nil
local uiStartPos = nil

bubble.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragActive = true
		dragMoved = false
		dragStartPos = input.Position
		uiStartPos = bubble.Position
	end
end)

bubble.InputChanged:Connect(function(input)
	if dragActive and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - dragStartPos
		if delta.Magnitude > 6 then
			dragMoved = true
		end
		if dragMoved then
			bubble.Position = UDim2.new(
				uiStartPos.X.Scale,
				uiStartPos.X.Offset + delta.X,
				uiStartPos.Y.Scale,
				uiStartPos.Y.Offset + delta.Y
			)
		end
	end
end)

bubble.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if dragActive and not dragMoved then
			tapSound()
			window.Visible = not window.Visible
		end
		dragActive = false
		dragStartPos = nil
	end
end)

safeNotify("Boost Hub", "Emote Panel ready.", 3)

task.spawn(function()
	runSearch("")
end)
