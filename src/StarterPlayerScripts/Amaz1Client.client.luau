--!strict



local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = ReplicatedStorage:WaitForChild("Client")
local Amaz1Screen = require(Client:WaitForChild("Amaz1Screen"))
local HudLayout = require(Client:WaitForChild("HudLayout"))
local MapCircles = require(Client:WaitForChild("MapCircles"))
local ScreenFlow = require(ReplicatedStorage:WaitForChild("ScreenFlow"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local player = Players.LocalPlayer
local SCANNER = "Amaz1 Scanner"
local COVERED = { "WindowOpen", "MenuOpen", "HudCovered", "InMenu", "InCreator" }
local LOW = 340
local TABLET_TOP = 172
local STICK = 244
local BIG_HIGH = 356
local EVERY = 0.1
local STALE = 2

local gui = UIStyle.Make("ScreenGui", { Name = "Amaz1", ResetOnSpawn = false, DisplayOrder = 4, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, Enabled = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui") })

local held: Tool? = nil
local screen: any = nil
local sampled = false
local SAMPLE: { Amaz1Screen.Row } = {
	{ Id = 1, Street = "Corrigan Av", Size = "Medium", Age = 720, X = -600, Z = 480, R = 160 }, { Id = 2, Street = "Ashby Rd", Size = "Small", Age = 1500, X = -900, Z = 300, R = 160 },
}

local function Rings(list: { Amaz1Screen.Row }, choice: number?)
	local rings = {}
	for _, row in if held then list else {} do
		table.insert(rings, { X = row.X, Z = row.Z, R = row.R, Picked = row.Id == choice })
	end
	MapCircles.Set(rings)
end



local function Place()
	if not screen then return end
	local device = HudLayout.Device()
	local phone = device == "Phone"
	local view = if workspace.CurrentCamera then workspace.CurrentCamera.ViewportSize else Vector2.new(1280, 720)
	screen.Look(if phone then "Small" else "Big")
	if phone and view.Y >= LOW then
		HudLayout.Put("Scanner", screen.Case, Vector2.zero, UDim2.fromOffset(4, 98), 0.9)
	elseif phone then
		HudLayout.Put("Scanner", screen.Case, Vector2.new(1, 0), UDim2.new(1, -8, 0, 42), 1)
	elseif device == "Tablet" then
		local map = HudLayout.Object("Map")
		local mapGui = map and map:FindFirstAncestorOfClass("ScreenGui")
		local top = if map and mapGui and map.AbsoluteSize.Y > 1 then map.AbsolutePosition.Y + map.AbsoluteSize.Y - mapGui.AbsolutePosition.Y + 5 else TABLET_TOP
		HudLayout.Put("Scanner", screen.Case, Vector2.zero, UDim2.fromOffset(6, top), math.clamp((view.Y - STICK - top - 8) / BIG_HIGH, 0.6, 1.2))
	else
		HudLayout.Put("Scanner", screen.Case, Vector2.new(1, 0.5), UDim2.new(1, -16, 0.5, -30), math.clamp(view.Y / 800, 0.9, 1.6))
	end
end

local function Make()
	if screen then return end
	screen = Amaz1Screen.New(gui, ("Route %d"):format(100 + math.abs(player.UserId) % 900), Rings)
	Place()
end

local function Clear(): boolean
	for _, name in COVERED do
		if player:GetAttribute(name) then return false end
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0 and not (character :: Model):GetAttribute("Downed")
end

local function Move()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	screen.Update(root and root.Position, root and root.CFrame.LookVector)
end

local running = false
local function Show()
	local sample = HudLayout.Sample("Scanner")
	if sample and not held then
		Make()
		if not sampled then screen.Set(SAMPLE) end
		sampled = true
	elseif sampled then
		sampled = false
		screen.Reset()
	end
	gui.Enabled = sample or (held ~= nil and Clear())
	if not gui.Enabled or running then return end
	running = true
	task.spawn(function()
		while gui.Enabled do
			Move()
			task.wait(EVERY)
		end
		running = false
	end)
end

local putAway = 0
local function Hold(tool: Tool?)
	if tool == held then return end
	held = tool
	if tool then
		Make()
		if os.clock() - putAway >= STALE then screen.Reset() end
	else
		putAway = os.clock()
	end
	if screen then screen.Show() end
	Show()
end

local links: { RBXScriptConnection } = {}
local function Watch(character: Model)
	for _, link in links do link:Disconnect() end
	table.clear(links)
	local function Look()
		local tool = character:FindFirstChildOfClass("Tool")
		Hold(if tool and tool.Name == SCANNER then tool else nil)
	end
	local function Hook(tool: Instance)
		if tool:IsA("Tool") and tool.Name == SCANNER and not tool:GetAttribute("Amaz1Hooked") then
			tool:SetAttribute("Amaz1Hooked", true)
			tool.Activated:Connect(function() if held == tool and gui.Enabled then screen.Next() end end)
		end
	end
	table.insert(links, character.ChildAdded:Connect(function(child) Hook(child) Look() end))
	table.insert(links, character.ChildRemoved:Connect(Look))
	table.insert(links, character:GetAttributeChangedSignal("Downed"):Connect(Show))
	for _, child in character:GetChildren() do Hook(child) end
	Look()
	local humanoid = character:WaitForChild("Humanoid", 30) :: Humanoid?
	if humanoid and player.Character == character then table.insert(links, humanoid.Died:Connect(function() Hold(nil) end)) end
end
player.CharacterAdded:Connect(Watch)
if player.Character then task.spawn(Watch, player.Character) end

for _, name in COVERED do player:GetAttributeChangedSignal(name):Connect(Show) end
ScreenFlow.HudBack:Connect(Show)
HudLayout.Watch("Scanner", function()
	Place()
	Show()
end)

local map: GuiObject? = nil
local function FollowMap()
	local object = HudLayout.Object("Map") :: any
	if not object or object == map then return end
	map = object
	object:GetPropertyChangedSignal("AbsoluteSize"):Connect(Place)
	object:GetPropertyChangedSignal("AbsolutePosition"):Connect(Place)
	Place()
end
HudLayout.Placed:Connect(function(id: string)
	if id == "Map" then FollowMap() end
end)
FollowMap()

local function Watching()
	local camera = workspace.CurrentCamera
	if camera then camera:GetPropertyChangedSignal("ViewportSize"):Connect(Place) end
	Place()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(Watching)
Watching()

ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Amaz1").OnClientEvent:Connect(function(new: { Amaz1Screen.Row })
	if screen then screen.Set(new) end
end)
