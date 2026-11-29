local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local AvatarEditorService = game:GetService("AvatarEditorService")
local HttpService = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")
local CoreGui = game:GetService("CoreGui")
​local localPlayer = Players.LocalPlayer
local camera = workspace.CurrentCamera
local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
​local function uiScale(px)
local viewHeight = (camera and camera.ViewportSize.Y) or 1080
local mult = isMobile and 1.45 or 1.0
return math.floor(px * (viewHeight / 1080) * mult)
end
​local function applyRadius(inst, px)
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, px)
corner.Parent = inst
return corner
end
​local function applyStroke(inst, color, thickness, transparency)
local stroke = Instance.new("UIStroke")
stroke.Color = color
stroke.Thickness = thickness or 1
stroke.Transparency = transparency or 0
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Parent = inst
return stroke
end
​-- Minimalist startup notification
pcall(function()
StarterGui:SetCore("SendNotification", {
Title = "BOOST HUB",
Text = "Luxury Edition initialized.",
Duration = 3
})
end)
​-- State & persistence
local Config = {
Speed = 1,
StopOnMove = true,
ActiveTab = "Catalog",
SortIndex = 1
}
​local SAVE_FILE = "BoostHub_Luxury_Emotes.json"
local savedEmotes = {}
​local function readSavedEmotes()
pcall(function()
if isfile and readfile and isfile(SAVE_FILE) then
local decoded = HttpService:JSONDecode(readfile(SAVE_FILE))
if type(decoded) == "table" then
savedEmotes = decoded
end
end
end)
end
​local function writeSavedEmotes()
pcall(function()
if writefile then
writefile(SAVE_FILE, HttpService:JSONEncode(savedEmotes))
end
end)
end
​readSavedEmotes()
​-- Character & animation controller
local character = localPlayer.Character or localPlayer.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local anchorPos = (character.PrimaryPart and character.PrimaryPart.Position) or Vector3.zero
​local activeTrack = nil
local moveWatcher = nil
​local function stopActiveEmote()
if activeTrack then
pcall(function()
activeTrack:Stop(0.1)
activeTrack:Destroy()
end)
activeTrack = nil
end
end
​local function bindCharacter(newChar)
character = newChar
humanoid = newChar:WaitForChild("Humanoid")
local root = newChar:WaitForChild("HumanoidRootPart", 5)
anchorPos = root and root.Position or Vector3.zero
activeTrack = nil
end
​localPlayer.CharacterAdded:Connect(bindCharacter)
​local function resolveAnimationId(rawId)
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
​local function playEmote(assetId)
if not humanoid or not humanoid.Parent then
return
end
stopActiveEmote()
​local anim = Instance.new("Animation")
anim.AnimationId = resolveAnimationId(assetId)
​local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
local track = animator:LoadAnimation(anim)
track.Priority = Enum.AnimationPriority.Action4
track.Looped = true
​for _, runningTrack in ipairs(animator:GetPlayingAnimationTracks()) do
if runningTrack.Priority ~= Enum.AnimationPriority.Action4 then
runningTrack:Stop(0.1)
end
end
​local root = character and character:FindFirstChild("HumanoidRootPart")
if root then
anchorPos = root.Position
end
​track:Play(0.1, 1, Config.Speed)
activeTrack = track
end
​moveWatcher = RunService.RenderStepped:Connect(function()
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
​-- Monochrome Luxury Palette (Obsidian Black, Pure White, Silver Hairlines)
local Palette = {
Obsidian = Color3.fromRGB(10, 10, 10),
Charcoal = Color3.fromRGB(18, 18, 18),
Elevated = Color3.fromRGB(26, 26, 26),
Control = Color3.fromRGB(34, 34, 34),
PureWhite = Color3.fromRGB(250, 250, 250),
OffWhite = Color3.fromRGB(220, 220, 220),
SilverMuted = Color3.fromRGB(130, 130, 130),
Hairline = Color3.fromRGB(52, 52, 52),
BrightLine = Color3.fromRGB(235, 235, 235)
}
​-- Root GUI setup
local hubGui = Instance.new("ScreenGui")
hubGui.Name = "BoostHubLuxuryBW"
hubGui.ResetOnSpawn = false
hubGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
hubGui.DisplayOrder = 950
hubGui.Parent = CoreGui
​local clickSfx = Instance.new("Sound")
clickSfx.SoundId = "rbxassetid://876939830"
clickSfx.Volume = 0.45
clickSfx.Parent = hubGui
​local function playClick()
pcall(function()
clickSfx:Play()
end)
end
​-- Compact Main Window
local panel = Instance.new("Frame")
panel.Name = "LuxuryPanel"
panel.Size = UDim2.new(0, uiScale(310), 0, uiScale(410))
panel.Position = UDim2.new(0.5, -uiScale(155), 0.5, -uiScale(205))
panel.BackgroundColor3 = Palette.Obsidian
panel.BorderSizePixel = 0
panel.Active = true
panel.Draggable = true
panel.Parent = hubGui
applyRadius(panel, 12)
applyStroke(panel, Palette.Hairline, 1)
​-- Subtle luxury inner sheen gradient
local panelGrad = Instance.new("UIGradient")
panelGrad.Color = ColorSequence.new({
ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
ColorSequenceKeypoint.new(1, Color3.fromRGB(210, 210, 210))
})
panelGrad.Rotation = 90
panelGrad.Parent = panel
​-- Header
local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, uiScale(38))
header.BackgroundColor3 = Palette.Charcoal
header.BorderSizePixel = 0
header.Parent = panel
applyRadius(header, 12)
​local headerBottomMask = Instance.new("Frame")
headerBottomMask.Size = UDim2.new(1, 0, 0, uiScale(10))
headerBottomMask.Position = UDim2.new(0, 0, 1, -uiScale(10))
headerBottomMask.BackgroundColor3 = Palette.Charcoal
headerBottomMask.BorderSizePixel = 0
headerBottomMask.Parent = header
​local headerDivider = Instance.new("Frame")
headerDivider.Size = UDim2.new(1, 0, 0, 1)
headerDivider.Position = UDim2.new(0, 0, 1, 0)
headerDivider.BackgroundColor3 = Palette.Hairline
headerDivider.BorderSizePixel = 0
headerDivider.Parent = header
​local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(0.65, 0, 1, 0)
titleLabel.Position = UDim2.new(0, uiScale(12), 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "BOOST HUB"
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.TextColor3 = Palette.PureWhite
titleLabel.TextSize = uiScale(13)
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = header
​local subtitleBadge = Instance.new("TextLabel")
subtitleBadge.Size = UDim2.new(0, uiScale(42), 0, uiScale(14))
subtitleBadge.Position = UDim2.new(0, uiScale(96), 0.5, -uiScale(7))
subtitleBadge.BackgroundColor3 = Palette.Obsidian
subtitleBadge.Text = "NOIR"
subtitleBadge.Font = Enum.Font.GothamBold
subtitleBadge.TextColor3 = Palette.SilverMuted
subtitleBadge.TextSize = uiScale(8)
subtitleBadge.Parent = header
applyRadius(subtitleBadge, 4)
applyStroke(subtitleBadge, Palette.Hairline, 1)
​local hideBtn = Instance.new("TextButton")
hideBtn.Size = UDim2.new(0, uiScale(24), 0, uiScale(22))
hideBtn.Position = UDim2.new(1, -uiScale(56), 0.5, -uiScale(11))
hideBtn.BackgroundColor3 = Palette.Elevated
hideBtn.Text = "–"
hideBtn.Font = Enum.Font.GothamBold
hideBtn.TextColor3 = Palette.PureWhite
hideBtn.TextSize = uiScale(12)
hideBtn.Parent = header
applyRadius(hideBtn, 6)
applyStroke(hideBtn, Palette.Hairline, 1)
​local exitBtn = Instance.new("TextButton")
exitBtn.Size = UDim2.new(0, uiScale(24), 0, uiScale(22))
exitBtn.Position = UDim2.new(1, -uiScale(28), 0.5, -uiScale(11))
exitBtn.BackgroundColor3 = Palette.Elevated
exitBtn.Text = "×"
exitBtn.Font = Enum.Font.GothamBold
exitBtn.TextColor3 = Palette.PureWhite
exitBtn.TextSize = uiScale(13)
exitBtn.Parent = header
applyRadius(exitBtn, 6)
applyStroke(exitBtn, Palette.Hairline, 1)
​-- Segmented Monochrome Navigation Bar
local navBar = Instance.new("Frame")
navBar.Size = UDim2.new(1, -uiScale(20), 0, uiScale(26))
navBar.Position = UDim2.new(0, uiScale(10), 0, uiScale(45))
navBar.BackgroundColor3 = Palette.Charcoal
navBar.BorderSizePixel = 0
navBar.Parent = panel
applyRadius(navBar, 7)
applyStroke(navBar, Palette.Hairline, 1)
​local catalogTab = Instance.new("TextButton")
catalogTab.Size = UDim2.new(0.5, -uiScale(3), 1, -uiScale(4))
catalogTab.Position = UDim2.new(0, uiScale(2), 0, uiScale(2))
catalogTab.BackgroundColor3 = Palette.PureWhite
catalogTab.Text = "CATALOG"
catalogTab.Font = Enum.Font.GothamBlack
catalogTab.TextColor3 = Palette.Obsidian
catalogTab.TextSize = uiScale(10)
catalogTab.Parent = navBar
applyRadius(catalogTab, 5)
​local savedTab = Instance.new("TextButton")
savedTab.Size = UDim2.new(0.5, -uiScale(3), 1, -uiScale(4))
savedTab.Position = UDim2.new(0.5, uiScale(1), 0, uiScale(2))
savedTab.BackgroundColor3 = Palette.Charcoal
savedTab.Text = "SAVED"
savedTab.Font = Enum.Font.GothamBold
savedTab.TextColor3 = Palette.SilverMuted
savedTab.TextSize = uiScale(10)
savedTab.Parent = navBar
applyRadius(savedTab, 5)
​-- Body Area
local bodyArea = Instance.new("Frame")
bodyArea.Size = UDim2.new(1, -uiScale(20), 1, -uiScale(80))
bodyArea.Position = UDim2.new(0, uiScale(10), 0, uiScale(76))
bodyArea.BackgroundTransparency = 1
bodyArea.Parent = panel
​local catalogView = Instance.new("Frame")
catalogView.Size = UDim2.new(1, 0, 1, 0)
catalogView.BackgroundTransparency = 1
catalogView.Parent = bodyArea
​local savedView = Instance.new("Frame")
savedView.Size = UDim2.new(1, 0, 1, 0)
savedView.BackgroundTransparency = 1
savedView.Visible = false
savedView.Parent = bodyArea
​-- Top Controls Row (Search + Sort + StopOnMove + Speed)
local filterRow = Instance.new("Frame")
filterRow.Size = UDim2.new(1, 0, 0, uiScale(26))
filterRow.BackgroundTransparency = 1
filterRow.Parent = catalogView
​local searchInput = Instance.new("TextBox")
searchInput.Size = UDim2.new(0.36, 0, 1, 0)
searchInput.BackgroundColor3 = Palette.Charcoal
searchInput.PlaceholderText = "Search..."
searchInput.PlaceholderColor3 = Palette.SilverMuted
searchInput.Text = ""
searchInput.TextColor3 = Palette.PureWhite
searchInput.Font = Enum.Font.Gotham
searchInput.TextSize = uiScale(10)
searchInput.ClearTextOnFocus = false
searchInput.Parent = filterRow
applyRadius(searchInput, 6)
applyStroke(searchInput, Palette.Hairline, 1)
​local sortCycleBtn = Instance.new("TextButton")
sortCycleBtn.Size = UDim2.new(0.26, -uiScale(3), 1, 0)
sortCycleBtn.Position = UDim2.new(0.37, 0, 0, 0)
sortCycleBtn.BackgroundColor3 = Palette.Elevated
sortCycleBtn.Text = "Best"
sortCycleBtn.Font = Enum.Font.GothamBold
sortCycleBtn.TextColor3 = Palette.OffWhite
sortCycleBtn.TextSize = uiScale(10)
sortCycleBtn.Parent = filterRow
applyRadius(sortCycleBtn, 6)
applyStroke(sortCycleBtn, Palette.Hairline, 1)
​local moveStopBtn = Instance.new("TextButton")
moveStopBtn.Size = UDim2.new(0.22, -uiScale(3), 1, 0)
moveStopBtn.Position = UDim2.new(0.635, 0, 0, 0)
moveStopBtn.BackgroundColor3 = Palette.PureWhite
moveStopBtn.Text = "Stop: ON"
moveStopBtn.Font = Enum.Font.GothamBold
moveStopBtn.TextColor3 = Palette.Obsidian
moveStopBtn.TextSize = uiScale(9)
moveStopBtn.Parent = filterRow
applyRadius(moveStopBtn, 6)
applyStroke(moveStopBtn, Palette.Hairline, 1)
​local speedInput = Instance.new("TextBox")
speedInput.Size = UDim2.new(0.14, 0, 1, 0)
speedInput.Position = UDim2.new(0.86, 0, 0, 0)
speedInput.BackgroundColor3 = Palette.Charcoal
speedInput.Text = "1.0x"
speedInput.Font = Enum.Font.GothamBold
speedInput.TextColor3 = Palette.PureWhite
speedInput.TextSize = uiScale(10)
speedInput.ClearTextOnFocus = false
speedInput.Parent = filterRow
applyRadius(speedInput, 6)
applyStroke(speedInput, Palette.Hairline, 1)
​-- Sort options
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
​local SortOptions = {
{ Label = "Best", SortType = Enum.CatalogSortType.Relevance, Shuffle = false },
{ Label = "Top Sold", SortType = safeSortEnum("MostSales", "Bestselling"), Shuffle = false },
{ Label = "Latest", SortType = Enum.CatalogSortType.RecentlyCreated, Shuffle = false },
{ Label = "Top Favs", SortType = safeSortEnum("MostFavorited", "Favorited"), Shuffle = false },
{ Label = "High Price", SortType = Enum.CatalogSortType.PriceHighToLow, Shuffle = false },
{ Label = "Mix", SortType = Enum.CatalogSortType.Relevance, Shuffle = true }
}
​local runCatalogQuery
​sortCycleBtn.MouseButton1Click:Connect(function()
playClick()
Config.SortIndex = (Config.SortIndex % #SortOptions) + 1
local opt = SortOptions[Config.SortIndex]
sortCycleBtn.Text = opt.Label
if runCatalogQuery then
runCatalogQuery(searchInput.Text)
end
end)
​moveStopBtn.MouseButton1Click:Connect(function()
playClick()
Config.StopOnMove = not Config.StopOnMove
moveStopBtn.Text = Config.StopOnMove and "Stop: ON" or "Stop: OFF"
moveStopBtn.BackgroundColor3 = Config.StopOnMove and Palette.PureWhite or Palette.Charcoal
moveStopBtn.TextColor3 = Config.StopOnMove and Palette.Obsidian or Palette.SilverMuted
end)
​speedInput.FocusLost:Connect(function()
local numeric = tonumber(string.match(speedInput.Text, "%d+%.?%d*"))
if numeric then
Config.Speed = math.clamp(numeric, 0.1, 5)
if activeTrack and activeTrack.IsPlaying then
activeTrack:AdjustSpeed(Config.Speed)
end
end
speedInput.Text = string.format("%.1fx", Config.Speed)
end)
​-- Compact 2-Column Grid Containers
local function createEmoteGrid(parent, topOffset, bottomOffset)
local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, 0, 1, -(topOffset + bottomOffset))
scroll.Position = UDim2.new(0, 0, 0, topOffset)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 2
scroll.ScrollBarImageColor3 = Palette.OffWhite
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.Parent = parent
​local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0.485, 0, 0, uiScale(86))
grid.CellPadding = UDim2.new(0.03, 0, 0, uiScale(7))
grid.FillDirectionMaxCells = 2
grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = scroll
​return scroll, grid
end
​local catalogScroll, catalogGrid = createEmoteGrid(catalogView, uiScale(32), uiScale(30))
local savedScroll, savedGrid = createEmoteGrid(savedView, 0, 0)
​-- Pagination Bar
local pagerRow = Instance.new("Frame")
pagerRow.Size = UDim2.new(1, 0, 0, uiScale(24))
pagerRow.Position = UDim2.new(0, 0, 1, -uiScale(24))
pagerRow.BackgroundTransparency = 1
pagerRow.Parent = catalogView
​local prevPageBtn = Instance.new("TextButton")
prevPageBtn.Size = UDim2.new(0.26, 0, 1, 0)
prevPageBtn.BackgroundColor3 = Palette.Elevated
prevPageBtn.Text = "‹ PREV"
prevPageBtn.Font = Enum.Font.GothamBold
prevPageBtn.TextColor3 = Palette.PureWhite
prevPageBtn.TextSize = uiScale(9)
prevPageBtn.Parent = pagerRow
applyRadius(prevPageBtn, 6)
applyStroke(prevPageBtn, Palette.Hairline, 1)
​local pageCounter = Instance.new("TextLabel")
pageCounter.Size = UDim2.new(0.48, 0, 1, 0)
pageCounter.Position = UDim2.new(0.26, 0, 0, 0)
pageCounter.BackgroundTransparency = 1
pageCounter.Text = "PAGE 01"
pageCounter.Font = Enum.Font.GothamBold
pageCounter.TextColor3 = Palette.SilverMuted
pageCounter.TextSize = uiScale(9)
pageCounter.Parent = pagerRow
​local nextPageBtn = Instance.new("TextButton")
nextPageBtn.Size = UDim2.new(0.26, 0, 1, 0)
nextPageBtn.Position = UDim2.new(0.74, 0, 0, 0)
nextPageBtn.BackgroundColor3 = Palette.Elevated
nextPageBtn.Text = "NEXT ›"
nextPageBtn.Font = Enum.Font.GothamBold
nextPageBtn.TextColor3 = Palette.PureWhite
nextPageBtn.TextSize = uiScale(9)
nextPageBtn.Parent = pagerRow
applyRadius(nextPageBtn, 6)
applyStroke(nextPageBtn, Palette.Hairline, 1)
​-- Sleek Monochrome Emote Tile Builder
local refreshSavedList
​local function buildEmoteTile(item, savedMode, orderIndex)
local assetId = item.AssetId or item.Id
local displayTitle = item.Name or "Emote"
​local tile = Instance.new("Frame")
tile.Name = "LuxuryTile"
tile.LayoutOrder = orderIndex or 1
tile.BackgroundColor3 = Palette.Charcoal
tile.BorderSizePixel = 0
applyRadius(tile, 8)
applyStroke(tile, Palette.Hairline, 1)
​local thumbFrame = Instance.new("Frame")
thumbFrame.Size = UDim2.new(0, uiScale(42), 0, uiScale(42))
thumbFrame.Position = UDim2.new(0, uiScale(6), 0, uiScale(6))
thumbFrame.BackgroundColor3 = Palette.Obsidian
thumbFrame.Parent = tile
applyRadius(thumbFrame, 6)
applyStroke(thumbFrame, Palette.Hairline, 1)
​local thumb = Instance.new("ImageLabel")
thumb.Size = UDim2.new(1, -4, 1, -4)
thumb.Position = UDim2.new(0, 2, 0, 2)
thumb.BackgroundTransparency = 1
thumb.ScaleType = Enum.ScaleType.Fit
thumb.Parent = thumbFrame
pcall(function()
thumb.Image = "rbxthumb://type=Asset&id=" .. tostring(assetId) .. "&w=150&h=150"
end)
​local label = Instance.new("TextLabel")
label.Size = UDim2.new(1, -uiScale(56), 0, uiScale(40))
label.Position = UDim2.new(0, uiScale(53), 0, uiScale(7))
label.BackgroundTransparency = 1
label.Text = displayTitle
label.TextColor3 = Palette.PureWhite
label.Font = Enum.Font.GothamBold
label.TextSize = uiScale(10)
label.TextWrapped = true
label.TextTruncate = Enum.TextTruncate.AtEnd
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextYAlignment = Enum.TextYAlignment.Top
label.Parent = tile
​local playBtn = Instance.new("TextButton")
playBtn.Size = UDim2.new(0.47, -uiScale(5), 0, uiScale(22))
playBtn.Position = UDim2.new(0, uiScale(6), 1, -uiScale(28))
playBtn.BackgroundColor3 = Palette.PureWhite
playBtn.Text = "PLAY"
playBtn.Font = Enum.Font.GothamBlack
playBtn.TextColor3 = Palette.Obsidian
playBtn.TextSize = uiScale(9)
playBtn.Parent = tile
applyRadius(playBtn, 5)
​playBtn.MouseButton1Click:Connect(function()
playClick()
playEmote(assetId)
end)
​local actionBtn = Instance.new("TextButton")
actionBtn.Size = UDim2.new(0.47, -uiScale(5), 0, uiScale(22))
actionBtn.Position = UDim2.new(0.5, uiScale(1), 1, -uiScale(28))
actionBtn.BackgroundColor3 = Palette.Elevated
actionBtn.Font = Enum.Font.GothamBold
actionBtn.TextColor3 = Palette.OffWhite
actionBtn.TextSize = uiScale(9)
actionBtn.Parent = tile
applyRadius(actionBtn, 5)
applyStroke(actionBtn, Palette.Hairline, 1)
​if savedMode then
actionBtn.Text = "DEL"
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
writeSavedEmotes()
actionBtn.Text = "✓"
task.delay(0.6, function()
if actionBtn and actionBtn.Parent then
actionBtn.Text = "SAVE"
end
end)
end)
end
​return tile
end
​-- Catalog Fetch & Exact Page History Pagination
local activeKeyword = ""
local activePages = nil
local currentPage = 1
local busyFetching = false
local pageHistory = {}
local debounceTask = nil
​local function requestCatalogPages(keyword)
local opt = SortOptions[Config.SortIndex]
local params = CatalogSearchParams.new()
params.SearchKeyword = keyword or ""
params.AssetTypes = { Enum.AvatarAssetType.EmoteAnimation }
params.SortType = opt.SortType
params.Limit = 30
​local ok, pages = pcall(function()
return AvatarEditorService:SearchCatalog(params)
end)
return ok and pages or nil
end
​local function renderItems(items)
for _, child in ipairs(catalogScroll:GetChildren()) do
if child:IsA("Frame") then
child:Destroy()
end
end
​local opt = SortOptions[Config.SortIndex]
local list = table.clone(items)
if opt.Shuffle then
for i = #list, 2, -1 do
local pick = math.random(i)
list[i], list[pick] = list[pick], list[i]
end
end
​local localSeen = {}
local inserted = 0
for _, item in ipairs(list) do
local titleKey = string.lower(tostring(item.Name or ""))
if titleKey ~= "" and not localSeen[titleKey] then
localSeen[titleKey] = true
inserted += 1
local card = buildEmoteTile(item, false, inserted)
card.Parent = catalogScroll
end
end
​catalogScroll.CanvasSize = UDim2.new(0, 0, 0, catalogGrid.AbsoluteContentSize.Y + uiScale(10))
pageCounter.Text = string.format("PAGE %02d", currentPage)
prevPageBtn.Visible = currentPage > 1
nextPageBtn.Visible = activePages and (not activePages.IsFinished) or false
end
​local function loadCurrentCatalogPage()
if busyFetching or not activePages then
return
end
busyFetching = true
​local ok, items = pcall(function()
return activePages:GetCurrentPage()
end)
​if ok and type(items) == "table" and #items > 0 then
pageHistory[currentPage] = items
renderItems(items)
else
renderItems({})
end
​busyFetching = false
end
​runCatalogQuery = function(keyword)
activeKeyword = keyword or ""
currentPage = 1
pageHistory = {}
activePages = requestCatalogPages(activeKeyword)
loadCurrentCatalogPage()
end
​searchInput:GetPropertyChangedSignal("Text"):Connect(function()
if debounceTask then
task.cancel(debounceTask)
end
debounceTask = task.delay(0.5, function()
runCatalogQuery(searchInput.Text)
end)
end)
​nextPageBtn.MouseButton1Click:Connect(function()
playClick()
if busyFetching or not activePages or activePages.IsFinished then
return
end
​local targetPage = currentPage + 1
if pageHistory[targetPage] then
currentPage = targetPage
renderItems(pageHistory[targetPage])
return
end
​busyFetching = true
local ok = pcall(function()
activePages:AdvanceToNextPageAsync()
end)
busyFetching = false
​if ok then
currentPage = targetPage
loadCurrentCatalogPage()
end
end)
​prevPageBtn.MouseButton1Click:Connect(function()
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
​-- Saved Tab Rendering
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
​local function setTab(tabName)
Config.ActiveTab = tabName
local isCatalog = tabName == "Catalog"
catalogView.Visible = isCatalog
savedView.Visible = not isCatalog
​catalogTab.BackgroundColor3 = isCatalog and Palette.PureWhite or Palette.Charcoal
catalogTab.TextColor3 = isCatalog and Palette.Obsidian or Palette.SilverMuted
​savedTab.BackgroundColor3 = (not isCatalog) and Palette.PureWhite or Palette.Charcoal
savedTab.TextColor3 = (not isCatalog) and Palette.Obsidian or Palette.SilverMuted
​if not isCatalog then
refreshSavedList()
end
end
​catalogTab.MouseButton1Click:Connect(function()
playClick()
setTab("Catalog")
end)
​savedTab.MouseButton1Click:Connect(function()
playClick()
setTab("Saved")
end)
​-- Close Confirmation Modal
local confirmModal = Instance.new("Frame")
confirmModal.Size = UDim2.new(1, 0, 1, 0)
confirmModal.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
confirmModal.BackgroundTransparency = 0.35
confirmModal.Visible = false
confirmModal.ZIndex = 20
confirmModal.Parent = panel
applyRadius(confirmModal, 12)
​local modalCard = Instance.new("Frame")
modalCard.Size = UDim2.new(0.8, 0, 0, uiScale(96))
modalCard.Position = UDim2.new(0.1, 0, 0.5, -uiScale(48))
modalCard.BackgroundColor3 = Palette.Charcoal
modalCard.ZIndex = 21
modalCard.Parent = confirmModal
applyRadius(modalCard, 10)
applyStroke(modalCard, Palette.BrightLine, 1)
​local modalTitle = Instance.new("TextLabel")
modalTitle.Size = UDim2.new(1, -uiScale(16), 0, uiScale(34))
modalTitle.Position = UDim2.new(0, uiScale(8), 0, uiScale(10))
modalTitle.BackgroundTransparency = 1
modalTitle.Text = "CLOSE BOOST HUB?"
modalTitle.Font = Enum.Font.GothamBlack
modalTitle.TextColor3 = Palette.PureWhite
modalTitle.TextSize = uiScale(11)
modalTitle.ZIndex = 22
modalTitle.Parent = modalCard
​local confirmYes = Instance.new("TextButton")
confirmYes.Size = UDim2.new(0.42, 0, 0, uiScale(28))
confirmYes.Position = UDim2.new(0.06, 0, 1, -uiScale(38))
confirmYes.BackgroundColor3 = Palette.PureWhite
confirmYes.Text = "CLOSE"
confirmYes.Font = Enum.Font.GothamBlack
confirmYes.TextColor3 = Palette.Obsidian
confirmYes.TextSize = uiScale(10)
confirmYes.ZIndex = 22
confirmYes.Parent = modalCard
applyRadius(confirmYes, 6)
​local confirmNo = Instance.new("TextButton")
confirmNo.Size = UDim2.new(0.42, 0, 0, uiScale(28))
confirmNo.Position = UDim2.new(0.52, 0, 1, -uiScale(38))
confirmNo.BackgroundColor3 = Palette.Elevated
confirmNo.Text = "CANCEL"
confirmNo.Font = Enum.Font.GothamBold
confirmNo.TextColor3 = Palette.PureWhite
confirmNo.TextSize = uiScale(10)
confirmNo.ZIndex = 22
confirmNo.Parent = modalCard
applyRadius(confirmNo, 6)
applyStroke(confirmNo, Palette.Hairline, 1)
​-- Compact Floating Reopen Button
local reopenChip = Instance.new("TextButton")
reopenChip.Name = "BoostHubLuxuryChip"
reopenChip.Size = UDim2.new(0, uiScale(42), 0, uiScale(42))
reopenChip.Position = UDim2.new(0, uiScale(14), 0.5, 0)
reopenChip.AnchorPoint = Vector2.new(0, 0.5)
reopenChip.BackgroundColor3 = Palette.Obsidian
reopenChip.Text = "BH"
reopenChip.Font = Enum.Font.GothamBlack
reopenChip.TextColor3 = Palette.PureWhite
reopenChip.TextSize = uiScale(13)
reopenChip.ZIndex = 30
reopenChip.Parent = hubGui
applyRadius(reopenChip, uiScale(21))
applyStroke(reopenChip, Palette.PureWhite, 1.5)
​hideBtn.MouseButton1Click:Connect(function()
playClick()
panel.Visible = false
end)
​exitBtn.MouseButton1Click:Connect(function()
playClick()
confirmModal.Visible = true
end)
​confirmNo.MouseButton1Click:Connect(function()
playClick()
confirmModal.Visible = false
end)
​confirmYes.MouseButton1Click:Connect(function()
playClick()
stopActiveEmote()
if moveWatcher then
moveWatcher:Disconnect()
moveWatcher = nil
end
hubGui:Destroy()
end)
​-- Drag + tap detection on reopen chip
local chipDragging = false
local chipDragMoved = false
local chipStartInput = nil
local chipStartPos = nil
​reopenChip.InputBegan:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
chipDragging = true
chipDragMoved = false
chipStartInput = input.Position
chipStartPos = reopenChip.Position
end
end)
​reopenChip.InputChanged:Connect(function(input)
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
​reopenChip.InputEnded:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
if chipDragging and not chipDragMoved then
playClick()
panel.Visible = not panel.Visible
end
chipDragging = false
chipStartInput = nil
end
end)
​-- Initial load
task.spawn(function()
runCatalogQuery("")
end)
