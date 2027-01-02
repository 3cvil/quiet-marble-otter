--!strict


local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Kit)

local Captive = {}
Captive.__index = Captive

local NAME = "BanShowView"
local DROPS = "rbxassetid://958493645"
local CORE = { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu, Enum.CoreGuiType.SelfView, Enum.CoreGuiType.Captures }
local EVERY = 0.25


function Captive.new(own: CFrame?, fov: number?, folder: Instance?)
	local player = Players.LocalPlayer
	local camera = workspace.CurrentCamera
	local self = setmetatable({ Wanted = {} :: { [LayerCollector]: boolean }, Links = {} :: { RBXScriptConnection }, Core = {} :: { [Enum.CoreGuiType]: boolean }, Next = 0, Own = own or camera.CFrame, Fov = fov or camera.FieldOfView, Kind = camera.CameraType, Mouse = UserInputService.MouseIconEnabled, Folder = folder }, Captive)
	local gui = player:WaitForChild("PlayerGui")
	self.Gui = Kit.Make("ScreenGui", { Name = NAME, IgnoreGuiInset = true, DisplayOrder = 900, ResetOnSpawn = false }, gui)
	self.Veil = Kit.Make("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundTransparency = 1, Active = false }, self.Gui)
	self.Lens = {}
	for i = 1, 2 do
		self.Lens[i] = Kit.Make("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1.3, 1.3), Image = DROPS, ImageTransparency = 1, ScaleType = Enum.ScaleType.Crop, ZIndex = 0 }, self.Gui)
	end
	local function Cover(thing: Instance)
		if not thing:IsA("LayerCollector") or thing == self.Gui or self.Wanted[thing] ~= nil then return end
		self.Wanted[thing] = thing.Enabled
		thing.Enabled = false
		table.insert(self.Links, thing:GetPropertyChangedSignal("Enabled"):Connect(function()
			if self.Over or not thing.Enabled then return end
			self.Wanted[thing] = true
			thing.Enabled = false
		end))
	end
	for _, thing in gui:GetDescendants() do Cover(thing) end
	table.insert(self.Links, gui.DescendantAdded:Connect(Cover))
	for _, kind in CORE do self.Core[kind] = StarterGui:GetCoreGuiEnabled(kind) end
	self.Core[Enum.CoreGuiType.Chat] = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Chat)
	self:Keep()
	player:SetAttribute("Captive", true)
	return self
end


local function Bodies(self: any, hidden: boolean)
	for _, copy in if self.Folder then self.Folder:GetChildren() else {} do
		local player = Players:GetPlayerByUserId(copy:GetAttribute("UserId") or 0)
		for _, thing in if player and player.Character then player.Character:GetDescendants() else {} do
			if thing:IsA("BasePart") or thing:IsA("Decal") then
				thing.LocalTransparencyModifier = if hidden then 1 else 0
			elseif thing:IsA("BillboardGui") and thing.Name == "NametagGUI" then
				thing.Enabled = not hidden
			end
		end
	end
end

function Captive.Keep(self: any)
	Bodies(self, true)
	for _, kind in CORE do
		if StarterGui:GetCoreGuiEnabled(kind) then StarterGui:SetCoreGuiEnabled(kind, false) end
	end
	if not StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Chat) then StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true) end
end


function Captive.Update(self: any, view: CFrame, fov: number, veil: number, colour: Color3, wet: number)
	if os.clock() >= self.Next then
		self.Next = os.clock() + EVERY
		self:Keep()
	end
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame, camera.Focus, camera.FieldOfView = view, view * CFrame.new(0, 0, -12), fov
	UserInputService.MouseBehavior, UserInputService.MouseIconEnabled = Enum.MouseBehavior.Default, true
	self.Veil.BackgroundColor3, self.Veil.BackgroundTransparency = colour, 1 - veil
	for i, glass in self.Lens do
		local since = wet - (i - 1) * 0.35
		local show = if since > 0 and since < 3 then 0.5 * (1 - since / 3) else 0
		glass.ImageTransparency = 1 - show
		glass.Position = UDim2.fromScale(-0.15 * i, -0.3 + 0.05 * math.max(since, 0) * i)
	end
end

function Captive.Destroy(self: any)
	self.Over = true
	for _, link in self.Links do link:Disconnect() end
	for thing, on in self.Wanted do
		if thing.Parent then thing.Enabled = on end
	end
	for kind, on in self.Core do StarterGui:SetCoreGuiEnabled(kind, on) end
	Players.LocalPlayer:SetAttribute("Captive", nil)
	Bodies(self, false)
	UserInputService.MouseIconEnabled = self.Mouse
	local camera = workspace.CurrentCamera
	camera.CameraType, camera.FieldOfView = Enum.CameraType.Custom, self.Fov
	local humanoid = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then camera.CameraSubject = humanoid end
	self.Gui:Destroy()
end

return Captive
