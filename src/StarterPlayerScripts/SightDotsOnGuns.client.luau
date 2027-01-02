

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = ReplicatedStorage:WaitForChild("Client")
local SightDots = require(Client:WaitForChild("SightDots"))
local GunMods = require(ReplicatedStorage:WaitForChild("GunMods"))

local OPTICS = { "RedDot", "Holo", "Scope" }
local player = Players.LocalPlayer
local lit: { [Tool]: { Shown: { BillboardGui }, Remove: () -> () } } = {}

local function FirstPerson(): boolean
	local camera = workspace.CurrentCamera
	return camera ~= nil and camera:FindFirstChild("Viewmodel") ~= nil
end
local function ShowOwn()
	for tool, dots in lit do
		local on = not (tool.Parent == player.Character and FirstPerson())
		for _, gui in dots.Shown do gui.Enabled = on end
	end
end

local function Refresh(tool: Tool)
	local old = lit[tool]
	if old then
		lit[tool] = nil
		old.Remove()
	end
	if not tool:IsDescendantOf(workspace) or tool:GetAttribute("BuiltInOptic") then return end
	local fitted = GunMods.Fitted(tool)
	for _, id in OPTICS do
		if fitted[id] then return end
	end
	local shown, remove = SightDots.OnGun(tool)
	if shown and remove then lit[tool] = { Shown = shown, Remove = remove } end
	ShowOwn()
end

local watched: { [Instance]: { RBXScriptConnection } } = {}
local function Watch(tool: Instance)
	if not tool:IsA("Tool") or watched[tool] then return end

	local function Soon() task.delay(0.2, Refresh, tool) end
	watched[tool] = { tool.AncestryChanged:Connect(Soon), tool:GetAttributeChangedSignal("Mods"):Connect(Soon) }
	Soon()
end
for _, tool in CollectionService:GetTagged("Gun") do Watch(tool) end
CollectionService:GetInstanceAddedSignal("Gun"):Connect(Watch)
CollectionService:GetInstanceRemovedSignal("Gun"):Connect(function(tool)
	for _, connection in watched[tool] or {} do connection:Disconnect() end
	watched[tool] = nil
	lit[tool :: Tool] = nil
end)

local camera = workspace.CurrentCamera
local function Viewmodel(child: Instance)
	if child.Name == "Viewmodel" then task.defer(ShowOwn) end
end
camera.ChildAdded:Connect(Viewmodel)
camera.ChildRemoved:Connect(Viewmodel)
