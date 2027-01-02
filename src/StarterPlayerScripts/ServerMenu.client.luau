

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
if Hell.On() or workspace:GetAttribute("Learn") then return end

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local hopRF = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("ServerHop")

local player = Players.LocalPlayer
local GREY = Color3.fromRGB(190, 190, 196)
local GREEN = Color3.fromRGB(120, 200, 110)
local GOLD = Color3.fromRGB(232, 192, 92)
local MIDDLE = Vector2.new(0.5, 0.5)
local New, Label = UIStyle.Make, UIStyle.Label

local gui = New("ScreenGui", { Name = "ServerMenu", ResetOnSpawn = false, Enabled = false, IgnoreGuiInset = true, DisplayOrder = 7, Parent = player:WaitForChild("PlayerGui") })
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuPrompts"))(gui, "Enabled")
local panel = UIStyle.Window("Servers", { AnchorPoint = MIDDLE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(420, 440), Parent = gui })
local close = UIStyle.TextButton("X", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(44, 44), Parent = panel }, true)
local randomButton = UIStyle.TextButton("Random", { Position = UDim2.fromOffset(12, 62), Size = UDim2.new(0.5, -16, 0, 48), Parent = panel })
local voiceButton = UIStyle.TextButton("Voice", { Position = UDim2.new(0.5, 4, 0, 62), Size = UDim2.new(0.5, -16, 0, 48), Parent = panel })
Label("Friends", 16, { Position = UDim2.fromOffset(16, 118), Size = UDim2.new(0.5, -16, 0, 24), Parent = panel })
local status = Label("", 14, { Position = UDim2.new(0.5, 0, 0, 118), Size = UDim2.new(0.5, -16, 0, 24), TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Right, Parent = panel })
local version = Label("", 14, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -68, 0, 10), Size = UDim2.fromOffset(200, 44), TextXAlignment = Enum.TextXAlignment.Right, Parent = panel })

local function ShowVersion()
	local newest = workspace:GetAttribute("NewestVersion")
	local old = newest ~= nil and newest > game.PlaceVersion
	version.Text = ("Version %d%s"):format(game.PlaceVersion, if not newest then "" elseif old then ", old" else ", newest")
	version.TextColor3 = if not newest then GREY elseif old then GOLD else GREEN
end
ShowVersion()
workspace:GetAttributeChangedSignal("NewestVersion"):Connect(ShowVersion)
local scroll = New("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(12, 146), Size = UDim2.new(1, -24, 1, -158),
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = panel },
	{ New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })

local friendJobs: { string } = {}
local busy = false
local function Hop(what: string, detail: any)
	if busy then return end
	busy = true
	status.Text = "Joining"
	local ok, moved, why = pcall(hopRF.InvokeServer, hopRF, what, detail)
	busy = false
	if not ok or not moved then status.Text = if ok and why then why else "No answer" end
end
player:GetAttributeChangedSignal("Moving"):Connect(function()
	if gui.Enabled and not player:GetAttribute("Moving") and status.Text == "Joining" and not busy then status.Text = "Didn't work" end
end)
randomButton.Activated:Connect(function() Hop("Random", friendJobs) end)
voiceButton.Activated:Connect(function() Hop("Voice") end)

local function Row(friend, order: number)
	local row = UIStyle.Row("Frame", { Name = "Friend", Size = UDim2.new(1, -6, 0, 52), LayoutOrder = order, Parent = scroll })
	New("ImageLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(40, 40), Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(friend.VisitorId), Parent = row },
		{ New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	Label(friend.UserName, 16, { Position = UDim2.fromOffset(56, 0), Size = UDim2.new(1, -156, 1, 0), Parent = row })
	local join = UIStyle.TextButton("Join", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(84, 44), TextColor3 = GREEN, Parent = row }, true)
	join.Activated:Connect(function() Hop("Friend", friend.VisitorId) end)
end

local loading = false
local function Load()
	if loading then return end
	loading = true
	status.Text = "Looking"
	local ok, online = pcall(player.GetFriendsOnlineAsync, player, 200)
	loading = false
	for _, row in scroll:GetChildren() do
		if row.Name == "Friend" then row:Destroy() end
	end
	table.clear(friendJobs)
	if not ok then
		status.Text = "No answer"
		return
	end
	local count = 0
	for _, friend in online do
		local job = friend.GameId
		if friend.PlaceId ~= game.PlaceId or type(job) ~= "string" or job == "" or job == game.JobId then continue end
		count += 1
		if #friendJobs < 90 then table.insert(friendJobs, job) end
		Row(friend, count)
	end
	if not busy then status.Text = if count == 0 then "None playing" else "" end
end

local function SetOpen(open: boolean)
	local other = if open then gui.Parent:FindFirstChild("InviteMenu") else nil
	if other then other.Enabled = false end
	gui.Enabled = open
	if open then task.spawn(Load) end
end
close.Activated:Connect(function() SetOpen(false) end)
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PadClose"))(gui, "Enabled", function() SetOpen(false) end)


local TopbarIcons = require(script.Parent:WaitForChild("TopbarIcons"))
TopbarIcons.Add("Servers", TopbarIcons.DrawServers, 3, function() SetOpen(not gui.Enabled) end, "Servers")
require(ReplicatedStorage:WaitForChild("HudActions")).Register("Servers", 11, function() SetOpen(not gui.Enabled) end)
