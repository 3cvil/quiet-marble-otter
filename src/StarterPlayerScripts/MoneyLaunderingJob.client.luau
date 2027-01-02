



local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local CarriedMoney = require(ReplicatedStorage:WaitForChild("CarriedMoney"))
local Notify = require(ReplicatedStorage:WaitForChild("Notify"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local JobRE = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("MoneyLaunderingJob")
local Loot = ReplicatedStorage:WaitForChild("Tools"):WaitForChild("LaunderingLoot")
local DirtyMoney = Loot:WaitForChild("Dirty Money")
local CleanNotes = Loot:WaitForChild("Clean Bank Notes")

local player = Players.LocalPlayer
local LOAD = 20
local SEEN = 8
local EACH = 2
local ROUND = 0.36
local LET_GO, LANDS = math.rad(68), math.rad(-105)
local CARRIED = 0.55
local TRIPS = 0.55
local WASH_SECONDS = 21
local CLEAN_AT = 15
local FAST = 11

type Load = { Count: number, Ready: boolean, DoneAt: number, Shop: string, Worth: number, Laid: boolean }
type Loads = { [string]: Load }
local loads: Loads = {}
local theirs: Loads = {}

local function FindMachine(name: string): Instance?
	for _, machine in CollectionService:GetTagged("Washer") do
		if machine.Name == name and machine:FindFirstChild("HingePart") and machine:FindFirstChild("Tub") then return machine end
	end
	return nil
end

local function Dirty(): number
	local count = 0
	for _, holder in { player:FindFirstChildOfClass("Backpack") :: any, player.Character :: any } do
		for _, tool in holder:GetChildren() do
			if tool:IsA("Tool") and tool.Name == "Dirty Money" and not tool:GetAttribute("AdminGiven") then count += tool:GetAttribute("Bundles") or 1 end
		end
	end
	return count
end

local function Money(amount: number): string
	return "$" .. string.gsub(string.reverse(string.gsub(string.reverse(tostring(amount)), "(%d%d%d)", "%1,")), "^,", "")
end
local function TimeLeft(at: number): string
	local left = math.max(math.ceil(at - os.clock()), 1)
	return ("Time left %d:%02d"):format(left // 60, left % 60)
end


local function Words(name: string): string
	local mine = loads[name]
	if mine then return if mine.Ready then "Collect " .. Money(mine.Worth) else TimeLeft(mine.DoneAt) end
	local wash = math.min(Dirty(), LOAD)
	return "Wash " .. (if wash > 0 then CarriedMoney.Say(wash) else "money")
end



type Drum = { Machine: Instance, Frame: CFrame, Stacks: { BasePart }, Seeds: { number }, Glow: BasePart, Light: PointLight, Suds: ParticleEmitter, Pace: number, Turned: number }
local drums: { [string]: Drum } = {}

local function Settle(drum: Drum)
	local count = #drum.Stacks
	for i, stack in drum.Stacks do
		local seed = drum.Seeds[i]
		local trip = (drum.Turned / (2 * math.pi) * TRIPS + i / count + seed * 0.1) % 1
		local top, low = Vector2.new(math.cos(LET_GO), math.sin(LET_GO)) * ROUND, Vector2.new(math.cos(LANDS), math.sin(LANDS)) * ROUND
		local at: Vector2
		if trip < CARRIED then
			local angle = LANDS + (LET_GO - LANDS) * trip / CARRIED
			at = Vector2.new(math.cos(angle), math.sin(angle)) * ROUND
		else
			local fell = (trip - CARRIED) / (1 - CARRIED)
			at = Vector2.new(top.X + (low.X - top.X) * fell - 0.16 * math.sin(math.pi * fell), top.Y + (low.Y - top.Y) * fell * fell)
		end
		local heap = Vector2.new((i - (count + 1) / 2) * 0.62 / count, -0.4 + (i % 3) * 0.11)
		at = heap:Lerp(at, drum.Pace)
		local roll = trip * 2 * math.pi * drum.Pace
		stack.CFrame = drum.Frame * CFrame.new(at.X, at.Y, -0.02 + (i % 3) * 0.07) * CFrame.Angles(roll + seed * 6, seed * 9, roll * 2 + seed * 4)
	end
	drum.Light.Brightness, drum.Suds.Rate = 0.5 + 1.1 * drum.Pace, 26 * drum.Pace
end

local function Fill(machine: any, tool: Tool, count: number)
	local tub = machine.Tub
	local old = drums[machine.Name]
	local pace, turned = if old then old.Pace else 0, if old then old.Turned else 0
	tub.MoneyTools:ClearAllChildren()
	local glow = Instance.new("Part")
	glow.Name, glow.Anchored, glow.CanCollide, glow.CanQuery, glow.CanTouch, glow.Transparency = "Glow", true, false, false, false, 1
	local frame = CFrame.lookAlong(tub.Position, tub.CFrame.LookVector)
	glow.Size, glow.CFrame = Vector3.new(0.9, 0.7, 0.1), frame * CFrame.new(0, -0.08, -0.14)
	local light = Instance.new("PointLight")
	light.Range, light.Color, light.Shadows, light.Parent = 3, Color3.fromRGB(236, 246, 255), false, glow
	local suds = Instance.new("ParticleEmitter")
	suds.Texture, suds.Color, suds.LightInfluence = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(Color3.fromRGB(232, 242, 248)), 0.7
	suds.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.08), NumberSequenceKeypoint.new(1, 0.24) })
	suds.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	suds.Lifetime, suds.Speed, suds.SpreadAngle, suds.Rate = NumberRange.new(0.3, 0.6), NumberRange.new(0.1, 0.5), Vector2.new(180, 180), 0
	suds.LockedToPart, suds.Parent = true, glow
	glow.Parent = tub.MoneyTools
	local drum: Drum = { Machine = machine, Frame = frame, Stacks = {}, Seeds = {}, Glow = glow, Light = light, Suds = suds, Pace = pace, Turned = turned }
	for i = 1, math.min(count * EACH, SEEN) do
		local stack = (tool :: any).Handle:Clone()
		for _, child in stack:GetChildren() do if not child:IsA("DataModelMesh") and not child:IsA("SurfaceAppearance") then child:Destroy() end end
		stack.Anchored, stack.CanCollide, stack.CanQuery, stack.CanTouch, stack.CastShadow = true, false, false, false, false
		stack.Parent = tub.MoneyTools
		drum.Stacks[i], drum.Seeds[i] = stack, math.random()
	end
	drums[machine.Name] = drum
	Settle(drum)
end

local showing: ProximityPrompt? = nil



local function Sign(name: string, load: Load)
	local sign = Instance.new("BillboardGui")
	sign.Name, sign.Size, sign.StudsOffsetWorldSpace = "WasherSign", UDim2.fromOffset(150, 30), Vector3.new(0, 2.9, 0)
	sign.MaxDistance, sign.LightInfluence, sign.ResetOnSpawn = 60, 0, false

	local words = UIStyle.Label("", 18, { Name = "Words", Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), TextXAlignment = Enum.TextXAlignment.Center, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.3, Parent = sign }) :: TextLabel
	UIStyle.Make("UICorner", { CornerRadius = UDim.new(0, 6), Parent = words })
	UIStyle.Make("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7), Parent = words })
	sign.Parent = player:WaitForChild("PlayerGui")
	while loads[name] == load do
		local machine = FindMachine(name) :: any
		sign.Adornee = machine and machine.HingePart
		sign.Enabled = not (showing and machine and showing:IsDescendantOf(machine))
		if machine and load.Laid and not machine.Tub.MoneyTools:FindFirstChild("Glow") then
			Fill(machine, if load.Ready or load.DoneAt - os.clock() < WASH_SECONDS - CLEAN_AT then CleanNotes else DirtyMoney, load.Count)
		end
		words.Text = if load.Ready then "Collect " .. Money(load.Worth) else TimeLeft(load.DoneAt)
		words.TextColor3 = if load.Ready then Color3.fromRGB(110, 225, 130) else Color3.new(1, 1, 1)
		task.wait(0.2)
	end
	sign:Destroy()
end


local function Spin(name: string, load: Load, book: Loads?)
	local from: Loads = book or loads
	local machine, stops = FindMachine(name), load.DoneAt - 1
	local sound = machine and machine.HingePart:FindFirstChild("Washing machine sound")
	if sound then
		sound.PlaybackSpeed, sound.Volume = 0.3, 0.1
		sound:Play()
		TweenService:Create(sound, TweenInfo.new(math.max(stops - os.clock(), 0), Enum.EasingStyle.Sine), { PlaybackSpeed = 1.8 }):Play()
	end
	local speed = 0
	while from[name] == load do
		local dt = RunService.PreRender:Wait()
		local on = os.clock() < stops
		speed += ((if on then FAST else 0) - speed) * math.min(1, dt * 1.5)
		if not on and speed < 0.3 then break end
		if not machine or not machine:IsDescendantOf(workspace) or not machine:FindFirstChild("Tub") then machine = FindMachine(name) end
		if machine then machine.Tub.CFrame *= CFrame.Angles(0, 0, speed * dt) end
		local drum = drums[name]
		if drum and drum.Glow.Parent then
			drum.Pace, drum.Turned = math.clamp(speed / FAST, 0, 1), drum.Turned + speed * dt
			Settle(drum)
		end
	end
	local drum = drums[name]
	if drum and from[name] == load then
		drum.Pace = 0
		Settle(drum)
	end
end

local function Empty(name: string)
	drums[name] = nil
	local machine = FindMachine(name) :: any
	if not machine then return end
	machine.Tub.MoneyTools:ClearAllChildren()
	local sound = machine.HingePart:FindFirstChild("Washing machine sound")
	if sound then sound:Stop() end
end


local function Others(machine: Instance): (number, number)
	local most, done = 0, 0
	for who, count, at in string.gmatch(tostring(machine:GetAttribute("Inside") or ""), "(%d+),(%d+),([%d%.]+)") do
		local bundles = tonumber(count) or 0
		if tonumber(who) ~= player.UserId and bundles > most then most, done = bundles, tonumber(at) or 0 end
	end
	return most, done
end


local function Look(machine: any)
	local hinge = machine:FindFirstChild("HingePart")
	local take = hinge and hinge:FindFirstChild("TakePrompt")
	local count, done = Others(machine)
	if take then
		take.Enabled = count > 0
		if count > 0 then take.ActionText = "Take " .. CarriedMoney.Say(count) end
	end
	local name, old = machine.Name, theirs[machine.Name]
	local at = os.clock() + done - workspace:GetServerTimeNow()
	if count > 0 and not loads[name] then
		local tub = machine:FindFirstChild("Tub")
		if not tub or not tub:FindFirstChild("MoneyTools") then return end
		if old and old.Count == count and math.abs(old.DoneAt - at) < 0.5 then
			if not tub.MoneyTools:FindFirstChild("Glow") then Fill(machine, DirtyMoney, count) end
			return
		end
		local load: Load = { Count = count, Ready = false, DoneAt = at, Shop = "", Worth = 0, Laid = true }
		theirs[name] = load
		Fill(machine, DirtyMoney, count)
		task.spawn(Spin, name, load, theirs)
	elseif old then
		theirs[name] = nil
		if not loads[name] then Empty(name) end
	end
end
local function Watch(machine: Instance)
	machine:GetAttributeChangedSignal("Inside"):Connect(function() Look(machine) end)

	machine.DescendantAdded:Connect(function(thing)
		if thing.Name == "TakePrompt" or thing.Name == "MoneyTools" then task.defer(Look, machine) end
	end)
	Look(machine)
end
CollectionService:GetInstanceAddedSignal("Washer"):Connect(Watch)
for _, machine in CollectionService:GetTagged("Washer") do task.spawn(Watch, machine) end

local On = {}

function On.Wash(name: string, count: number, shop: string, worth: number)
	local load: Load = { Count = count, Ready = false, DoneAt = os.clock() + WASH_SECONDS, Shop = shop, Worth = worth, Laid = false }
	loads[name] = load
	if theirs[name] then
		theirs[name] = nil
		Empty(name)
	end
	task.spawn(Sign, name, load)
	local machine = FindMachine(name)
	if machine then Fill(machine, DirtyMoney, count) end
	load.Laid = true
	task.spawn(Spin, name, load)
	task.wait(CLEAN_AT)
	machine = FindMachine(name)
	if machine and loads[name] == load then Fill(machine, CleanNotes, count) end
end


local reminded = false
local function Remind(name: string, load: Load)
	if reminded then return end
	reminded = true
	repeat task.wait(1) until player:GetAttribute("IntroDone") and player.Character and not player:GetAttribute("InMenu") and not player:GetAttribute("InCreator")
	task.wait(4)
	if loads[name] == load and load.Ready then Notify.Show("Your cash is washed", "At " .. load.Shop) end
end


function On.Back(name: string, count: number, shop: string, worth: number, left: number)
	local load: Load = { Count = count, Ready = left <= 0, DoneAt = os.clock() + left, Shop = shop, Worth = worth, Laid = true }
	loads[name] = load
	task.spawn(Sign, name, load)
	task.spawn(Remind, name, load)
	if left > 1 then Spin(name, load) end
end

function On.Ready(name: string)
	if loads[name] then loads[name].Ready = true end
	local machine = FindMachine(name)
	local sound = machine and machine.HingePart:FindFirstChild("Washing machine sound")
	if sound then sound:Stop() end
end

function On.Collect(name: string)
	loads[name] = nil
	local machine = FindMachine(name)
	if not machine then return end
	Empty(name)
	Look(machine)
end


function On.Taken(name: string)
	loads[name] = nil
	Empty(name)
	local machine = FindMachine(name)
	if machine then Look(machine) end
end

function On.Took(name: string)
	local machine = FindMachine(name)
	local sound = machine and machine.HingePart:FindFirstChild("pickUpItem")
	if sound then sound:Play() end
end

JobRE.OnClientEvent:Connect(function(what: string, ...)
	if On[what] then On[what](...) end
end)

local function Say()
	local machine = showing and (showing :: any).Parent.Parent
	local words = if machine then Words(machine.Name) else ""
	if showing and showing.ActionText ~= words then showing.ActionText = words end
end
ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
	local machine = prompt.Parent and prompt.Parent.Parent
	if not machine or not machine:HasTag("Washer") or prompt.Name == "TakePrompt" then return end
	showing = prompt
	Say()
	while showing == prompt do
		task.wait(0.25)
		Say()
	end
end)
ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
	if showing == prompt then showing = nil end
end)
