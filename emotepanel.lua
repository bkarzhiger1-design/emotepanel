local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local AvatarEditorService = game:GetService("AvatarEditorService")
local HttpService = game:GetService("HttpService")
​local localPlayer = Players.LocalPlayer
if not localPlayer then
Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
localPlayer = Players.LocalPlayer
end
​-- Safe executor & API helpers (prevents "attempt to call a nil value")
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
​local function safeWriteFile(path, content)
if type(writefile) == "function" then
pcall(writefile, path, content)
end
end
​local function loadWindUI()
if type(game.HttpGet) ~= "function" and type(httpget) ~= "function" then
return nil
end
​local okFetch, source = pcall(function()
if type(game.HttpGet) == "function" then
return game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua")
end
return httpget("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua")
end)
​if not okFetch or type(source) ~= "string" or source == "" then
return nil
end
​if type(loadstring) ~= "function" then
return nil
end
​local okChunk, chunk = pcall(loadstring, source)
if not okChunk or type(chunk) ~= "function" then
return nil
end
​local okLib, lib = pcall(chunk)
if okLib and type(lib) == "table" then
return lib
end
return nil
end
​local WindUI = loadWindUI()
if not WindUI then
warn("[Boost Hub] Failed to load WindUI library.")
return
end
​-- State & persistence
local Config = {
Speed = 1,
StopOnMove = true,
SortIndex = 1
}
​local SAVE_FILE = "BoostHub_WindUI_Emotes.json"
local savedEmotes = {}
​local function loadSavedEmotes()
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
​local function persistSavedEmotes()
local ok, encoded = pcall(function()
return HttpService:JSONEncode(savedEmotes)
end)
if ok and type(encoded) == "string" then
safeWriteFile(SAVE_FILE, encoded)
end
end
​loadSavedEmotes()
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
if ok and type(objects) == "table" and #objects > 0 and objects[1] and objects[1]:IsA("Animation") then
if objects[1].AnimationId ~= "" then
return objects[1].AnimationId
end
end
return "rbxassetid://" .. idStr
end
​local function playEmote(assetId, emoteName)
if not humanoid or not humanoid.Parent then
return
end
stopActiveEmote()
​local anim = Instance.new("Animation")
anim.AnimationId = resolveAnimationId(assetId)
​local animator = humanoid:FindFirstChildOfClass("Animator")
if not animator then
animator = Instance.new("Animator")
animator.Parent = humanoid
end
​local okLoad, track = pcall(function()
return animator:LoadAnimation(anim)
end)
if not okLoad or not track then
return
end
​track.Priority = Enum.AnimationPriority.Action4
track.Looped = true
​pcall(function()
for _, runningTrack in ipairs(animator:GetPlayingAnimationTracks()) do
if runningTrack.Priority ~= Enum.AnimationPriority.Action4 then
runningTrack:Stop(0.1)
end
end
end)
​local root = character and character:FindFirstChild("HumanoidRootPart")
if root then
anchorPos = root.Position
end
​pcall(function()
track:Play(0.1, 1, Config.Speed)
end)
activeTrack = track
​pcall(function()
WindUI:Notify({
Title = "Boost Hub",
Content = "Playing: " .. tostring(emoteName or assetId),
Duration = 2.5
})
end)
end
​moveWatcher = RunService.RenderStepped:Connect(function()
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
​local root = character and character:FindFirstChild("HumanoidRootPart")
if not root then
return
end
​local moved = (root.Position - anchorPos).Magnitude > 0.12
local jumping = humanoid and humanoid:GetState() == Enum.HumanoidStateType.Jumping
if moved or jumping then
stopActiveEmote()
end
end)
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
{ Label = "Newest", SortType = Enum.CatalogSortType.RecentlyCreated, Shuffle = false },
{ Label = "Top Favs", SortType = safeSortEnum("MostFavorited", "Favorited"), Shuffle = false },
{ Label = "High Price", SortType = Enum.CatalogSortType.PriceHighToLow, Shuffle = false },
{ Label = "Mix", SortType = Enum.CatalogSortType.Relevance, Shuffle = true }
}
​local function getSortLabels()
local labels = {}
for _, opt in ipairs(SortOptions) do
table.insert(labels, opt.Label)
end
return labels
end
​-- Create WindUI Window
local Window = WindUI:CreateWindow({
Title = "Boost Hub",
Icon = "sparkles",
Author = "Emote Panel",
Folder = "BoostHub",
Size = UDim2.fromOffset(540, 380),
Transparent = true,
Theme = "Dark",
SideBarWidth = 150,
OpenButton = {
Title = "Boost Hub",
Icon = "sparkles",
CornerRadius = UDim.new(1, 0),
StrokeThickness = 1.5,
Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 190, 190)),
Draggable = true
}
})
​pcall(function()
Window:SetTheme("Dark")
end)
​local CatalogTab = Window:Tab({
Title = "Catalog",
Icon = "search"
})
​local SavedTab = Window:Tab({
Title = "Saved",
Icon = "bookmark"
})
​local ControlsSection = CatalogTab:Section({
Title = "Filters & Playback",
Opened = true
})
​local ResultsSection = CatalogTab:Section({
Title = "Catalog Emotes",
Opened = true
})
​local SavedSection = SavedTab:Section({
Title = "Saved Emotes",
Opened = true
})
​-- Pagination & catalog state
local activeKeyword = ""
local activePages = nil
local currentPage = 1
local busyFetching = false
local pageHistory = {}
local resultElements = {}
local savedElements = {}
​local pageStatusParagraph = nil
local prevBtnObj = nil
local nextBtnObj = nil
​local function clearElements(list)
for _, elem in ipairs(list) do
pcall(function()
if elem and elem.Destroy then
elem:Destroy()
end
end)
end
table.clear(list)
end
​local function isSaved(assetId)
for _, entry in ipairs(savedEmotes) do
if tostring(entry.Id) == tostring(assetId) or tostring(entry.AssetId) == tostring(assetId) then
return true
end
end
return false
end
​local function saveEmote(item)
local assetId = item.AssetId or item.Id
local title = tostring(item.Name or "Emote")
if not assetId or isSaved(assetId) then
return
end
table.insert(savedEmotes, {
Id = assetId,
AssetId = assetId,
Name = title
})
persistSavedEmotes()
end
​local function removeSavedEmote(assetId)
for idx, entry in ipairs(savedEmotes) do
if tostring(entry.Id) == tostring(assetId) or tostring(entry.AssetId) == tostring(assetId) then
table.remove(savedEmotes, idx)
break
end
end
persistSavedEmotes()
end
​local refreshSavedTab -- Forward declaration
​local function addCatalogEmoteRow(item)
local assetId = item.AssetId or item.Id
local title = tostring(item.Name or "Emote")
​local ok, btn = pcall(function()
return ResultsSection:Button({
Title = title,
Desc = "ID: " .. tostring(assetId) .. "  •  Click to Play",
Callback = function()
playEmote(assetId, title)
end
})
end)
​if ok and btn then
table.insert(resultElements, btn)
end
​local saveLabel = isSaved(assetId) and "Saved ✓" or "Save Emote"
local okSave, saveBtn = pcall(function()
return ResultsSection:Button({
Title = saveLabel,
Desc = "Add "" .. title .. "" to Saved tab",
Callback = function()
if not isSaved(assetId) then
saveEmote(item)
pcall(function()
saveBtn:SetTitle("Saved ✓")
end)
if refreshSavedTab then
refreshSavedTab()
end
end
end
})
end)
​if okSave and saveBtn then
table.insert(resultElements, saveBtn)
end
end
​local function renderCatalogPage(items)
clearElements(resultElements)
​local opt = SortOptions[Config.SortIndex] or SortOptions[1]
local list = {}
if type(items) == "table" then
for _, v in ipairs(items) do
table.insert(list, v)
end
end
​if opt.Shuffle then
for i = #list, 2, -1 do
local pick = math.random(i)
list[i], list[pick] = list[pick], list[i]
end
end
​local seenTitles = {}
local added = 0
for _, item in ipairs(list) do
local key = string.lower(tostring(item.Name or ""))
if key ~= "" and not seenTitles[key] then
seenTitles[key] = true
added += 1
addCatalogEmoteRow(item)
end
end
​if added == 0 then
local okEmpty, emptyPara = pcall(function()
return ResultsSection:Paragraph({
Title = "No Emotes Found",
Desc = "Try another keyword or switch sort mode."
})
end)
if okEmpty and emptyPara then
table.insert(resultElements, emptyPara)
end
end
​if pageStatusParagraph then
pcall(function()
pageStatusParagraph:SetDesc("Page " .. tostring(currentPage) .. " (" .. tostring(added) .. " shown)")
end)
end
end
​local function requestCatalogPages(keyword)
local opt = SortOptions[Config.SortIndex] or SortOptions[1]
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
​local function loadCurrentPage()
if busyFetching then
return
end
if not activePages then
renderCatalogPage({})
return
end
​busyFetching = true
local ok, items = pcall(function()
return activePages:GetCurrentPage()
end)
busyFetching = false
​if ok and type(items) == "table" and #items > 0 then
pageHistory[currentPage] = items
renderCatalogPage(items)
else
renderCatalogPage({})
end
end
​local function runCatalogSearch(keyword)
activeKeyword = keyword or ""
currentPage = 1
pageHistory = {}
activePages = requestCatalogPages(activeKeyword)
loadCurrentPage()
end
​-- Controls inside Catalog -> Filters & Playback
ControlsSection:Input({
Title = "Search Emotes",
Placeholder = "Type emote name...",
Callback = function(value)
runCatalogSearch(tostring(value or ""))
end
})
​ControlsSection:Dropdown({
Title = "Sort By",
Values = getSortLabels(),
Value = SortOptions[1].Label,
Callback = function(selected)
for idx, opt in ipairs(SortOptions) do
if opt.Label == selected then
Config.SortIndex = idx
break
end
end
runCatalogSearch(activeKeyword)
end
})
​ControlsSection:Toggle({
Title = "Stop on Move",
Desc = "Automatically stop emote when moving or jumping",
Value = Config.StopOnMove,
Callback = function(state)
Config.StopOnMove = state and true or false
end
})
​ControlsSection:Slider({
Title = "Playback Speed",
Step = 0.1,
Value = {
Min = 0.1,
Max = 5.0,
Default = Config.Speed
},
Callback = function(val)
local num = tonumber(val)
if num then
Config.Speed = math.clamp(num, 0.1, 5.0)
if activeTrack then
pcall(function()
if activeTrack.IsPlaying then
activeTrack:AdjustSpeed(Config.Speed)
end
end)
end
end
end
})
​ControlsSection:Button({
Title = "Stop Active Emote",
Desc = "Stop currently playing emote track",
Callback = function()
stopActiveEmote()
end
})
​-- Pagination controls
local okStatus, statusObj = pcall(function()
return ResultsSection:Paragraph({
Title = "Pagination",
Desc = "Page 1"
})
end)
if okStatus then
pageStatusParagraph = statusObj
end
​local okPrev, prevObj = pcall(function()
return ResultsSection:Button({
Title = "Previous Page",
Desc = "Go back to cached previous page",
Callback = function()
if busyFetching or currentPage <= 1 then
return
end
local targetPage = currentPage - 1
local cached = pageHistory[targetPage]
if cached then
currentPage = targetPage
renderCatalogPage(cached)
end
end
})
end)
if okPrev then
prevBtnObj = prevObj
end
​local okNext, nextObj = pcall(function()
return ResultsSection:Button({
Title = "Next Page",
Desc = "Advance to next catalog page",
Callback = function()
if busyFetching or not activePages then
return
end
​local targetPage = currentPage + 1
if pageHistory[targetPage] then
currentPage = targetPage
renderCatalogPage(pageHistory[targetPage])
return
end
​local finished = true
pcall(function()
finished = activePages.IsFinished
end)
if finished then
return
end
​busyFetching = true
local okAdvance = pcall(function()
activePages:AdvanceToNextPageAsync()
end)
busyFetching = false
​if okAdvance then
currentPage = targetPage
loadCurrentPage()
end
end
})
end)
if okNext then
nextBtnObj = nextObj
end
​-- Saved tab rendering
refreshSavedTab = function()
clearElements(savedElements)
​if #savedEmotes == 0 then
local okEmpty, emptyPara = pcall(function()
return SavedSection:Paragraph({
Title = "No Saved Emotes",
Desc = "Save emotes from the Catalog tab to keep them here."
})
end)
if okEmpty and emptyPara then
table.insert(savedElements, emptyPara)
end
return
end
​for _, entry in ipairs(savedEmotes) do
local assetId = entry.AssetId or entry.Id
local title = tostring(entry.Name or "Emote")
​local okPlay, playRow = pcall(function()
return SavedSection:Button({
Title = title,
Desc = "ID: " .. tostring(assetId) .. "  •  Click to Play",
Callback = function()
playEmote(assetId, title)
end
})
end)
if okPlay and playRow then
table.insert(savedElements, playRow)
end
​local okDel, delRow = pcall(function()
return SavedSection:Button({
Title = "Remove: " .. title,
Desc = "Delete from saved list",
Callback = function()
removeSavedEmote(assetId)
refreshSavedTab()
end
})
end)
if okDel and delRow then
table.insert(savedElements, delRow)
end
end
end
​refreshSavedTab()
​-- Cleanup on window destroy
pcall(function()
Window:OnDestroy(function()
stopActiveEmote()
if moveWatcher then
moveWatcher:Disconnect()
moveWatcher = nil
end
end)
end)
​-- Initial catalog load
task.spawn(function()
runCatalogSearch("")
end)
