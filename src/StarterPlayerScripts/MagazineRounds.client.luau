





local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AmmoTypes = require(ReplicatedStorage:WaitForChild("AmmoTypes"))
local GunMods = require(ReplicatedStorage:WaitForChild("GunMods"))
local GunTiming = require(ReplicatedStorage:WaitForChild("GunTiming"))
local MagRounds = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MagRounds"))
local BreakOpen = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("BreakOpen"))
local GunFX = require(ReplicatedStorage:WaitForChild("GunFX"))

local LocalPlayer = Players.LocalPlayer
local RANGE = 45
local LAG = 1


type State = { Live: number, InMag: number, Spent: number, Size: number }
type Draw = (state: State, near: boolean) -> ()

local function Show(part: BasePart, shown: boolean)
	local transparency = if shown then 0 else 1
	if part.Transparency ~= transparency then part.Transparency = transparency end
end


local function ByMesh(tool: Instance): { [string]: { BasePart } }
	local found = {}
	for _, item in tool:GetDescendants() do
		local part, mesh = nil, nil
		if item:IsA("MeshPart") then
			part, mesh = item, item.MeshId
		elseif item:IsA("SpecialMesh") and item.Parent and item.Parent:IsA("BasePart") then
			part, mesh = item.Parent, item.MeshId
		end
		local id = mesh and string.match(mesh, "%d+$")
		if part and id then
			found[id] = found[id] or {}
			table.insert(found[id], part)
		end
	end
	return found
end


local function Add(source: BasePart, beside: BasePart, handle: BasePart, offset: CFrame): (BasePart, Weld)
	local part = source:Clone()
	for _, child in part:GetChildren() do
		if not (child:IsA("DataModelMesh") or child:IsA("SurfaceAppearance")) then child:Destroy() end
	end
	part.Name = "Round"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false, false
	part.Massless = true
	part:SetAttribute("Round", true)
	part:SetAttribute("InMag", true)
	part:SetAttribute("AddedRound", true)
	part.CFrame = handle.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1, weld.C0 = handle, part, offset
	weld.Parent = part
	part.Parent = beside.Parent
	return part, weld
end




local STEP = 0.0409
local BLOCKS = { { Count = 28, Z = 0.413 }, { Count = 27, Z = 0.9608 } }
local MODELLED = 55
local ROUND_SIZE = Vector3.new(0.174, 0.0336, 0.0336)
local function RoundAt(block: number, index: number): Vector3
	local upper = index % 2 == 0
	return Vector3.new(if upper then -0.1301 else -0.0897, 0,
		BLOCKS[block].Z + (math.ceil(index / 2) - 1) * STEP + (if upper then 0.0157 else 0))
end

local function P90(tool: Instance, handle: BasePart): Draw?
	local meshes = ByMesh(tool)
	local window, plate = meshes["4996869318"], meshes["4997073835"]
	local back, front = meshes["4997080702"], meshes["4997079352"]
	local belt = require(ReplicatedStorage:WaitForChild("SaveIds")).Tool("M249")
	local cartridge = belt and belt:FindFirstChild("Cartridge", true)
	if not (window and plate and back and front and cartridge) then return nil end
	local blocks = { back[1], front[1] }
	for _, part in { window[1], back[1], front[1] } do part:SetAttribute("InMag", true) end
	for _, block in blocks do block:SetAttribute("Round", true) end

	window[1]:SetAttribute("TopMag", true)
	tool:SetAttribute("TopMag", true)

	local rest = handle.CFrame:ToObjectSpace(plate[1].CFrame)
	local follower, followerWeld = Add(plate[1], plate[1], handle, rest)
	follower.Transparency = 0
	plate[1].Transparency = 1


	local across = CFrame.fromMatrix(Vector3.zero, -Vector3.yAxis, -Vector3.xAxis)
	local round = cartridge:Clone()
	round:ClearAllChildren()
	round:SetAttribute("Belt", nil)
	round.Size, round.TextureID, round.Transparency = ROUND_SIZE, "", 1
	round.Color, round.Material, round.Reflectance = back[1].Color, back[1].Material, back[1].Reflectance
	local singles: { { any } } = {}
	for index = 1, BLOCKS[1].Count - 1 do
		singles[index] = { Add(round, back[1], handle, across + RoundAt(1, index)) }
	end
	local drawn = 1
	local last = RoundAt(2, BLOCKS[2].Count).Z
	return function(state, near)
		local shown = if state.InMag == 0 then 0 else MagRounds.Shown(state.Live, state.Size, MODELLED)
		local first = BLOCKS[1].Count
		local block = if shown >= first then 2 else 1
		local loose = if block == 2 then shown - first else shown
		if not near then
			Show(blocks[1], shown > 0)
			Show(blocks[2], loose * 2 > BLOCKS[2].Count and block == 2)
			loose = 0
		else
			Show(blocks[1], block == 2)
			Show(blocks[2], shown == MODELLED)
			if shown == MODELLED then loose = 0 end
		end
		for index, single in singles do
			if drawn ~= block then single[2].C0 = across + RoundAt(block, index) end
			Show(single[1], index <= loose)
		end
		drawn = block
		local z = if shown == 0 then BLOCKS[1].Z - STEP
			elseif block == 2 and shown > first then RoundAt(2, shown - first).Z
			else RoundAt(1, shown).Z
		followerWeld.C0 = rest + Vector3.new(0, 0, z - last)
	end
end



local function Draco(tool: Instance, handle: BasePart): Draw?
	local meshes = ByMesh(tool)
	local cartridge, plate = meshes["97583134522848"], meshes["70526823711275"]
	if not (cartridge and plate) then return nil end
	local chamber, follower = cartridge[1], plate[1]
	chamber:SetAttribute("Round", true)
	follower:SetAttribute("Round", true)
	follower:SetAttribute("InMag", true)
	local top = Add(chamber, follower, handle, handle.CFrame:ToObjectSpace(chamber.CFrame).Rotation + Vector3.new(-0.365, 0, -0.03))
	return function(state)
		Show(chamber, state.Live > state.InMag)
		Show(top, state.InMag > 0)
		Show(follower, state.InMag == 0)
	end
end

local function Ruger(tool: Instance): Draw?
	local cartridge = ByMesh(tool)["97558258172338"]
	if not cartridge then return nil end
	local top = cartridge[1]
	top:SetAttribute("Round", true)
	top:SetAttribute("InMag", true)
	return function(state) Show(top, state.InMag > 0) end
end



local function Revolver(tool: Instance): Draw?
	local meshes = ByMesh(tool)
	local whole, cases = meshes["8790979083"], meshes["8791044753"]
	if not (whole and cases and #whole == 8 and #cases == 16) then return nil end
	local chambers = {}
	for _, part in whole do chambers[tonumber(part.Name)] = { Live = { part }, Spent = nil } end
	for _, part in cases do
		part:SetAttribute("Round", true)
		local number = tonumber(part.Name)
		if number then
			chambers[number].Spent = part
			continue
		end
		local nearest, distance = nil, math.huge
		for _, chamber in chambers do
			local away = (chamber.Live[1].Position - part.Position).Magnitude
			if away < distance then nearest, distance = chamber, away end
		end
		table.insert(nearest.Live, part)
	end
	for _, part in whole do part:SetAttribute("Round", true) end
	return function(state)
		for number, holds in MagRounds.Chambers(#chambers, state.Live, state.Spent) do
			for _, part in chambers[number].Live do Show(part, holds == "live") end
			Show(chambers[number].Spent, holds == "spent")
		end
	end
end


local function BarrelShells(gun: Instance, tool: Instance): { BasePart }
	local shells = {}
	for index, name in (BreakOpen.Of(tool) :: any).Shells do shells[index] = gun:FindFirstChild(name, true) end
	return shells
end
local function DoubleBarrel(tool: Instance): Draw?
	local shells = BarrelShells(tool, tool)
	if #shells ~= 2 then return nil end
	for _, shell in shells do shell:SetAttribute("Round", true) end
	return function(state)
		for index, shell in shells do Show(shell, index <= state.Live + state.Spent) end
	end
end


local function ThrowShells(tool: Tool, held: State)
	local copy = if tool.Parent == LocalPlayer.Character then workspace.CurrentCamera:FindFirstChild("Viewmodel") else nil
	local shells = BarrelShells(copy or tool, tool)
	for index = held.Live + 1, held.Live + held.Spent do
		if shells[index] then GunFX.ThrowShell(tool, shells[index]) end
	end
end



type Kind = { Make: (tool: Instance, handle: BasePart) -> Draw?, Out: number?, In: number, Empties: boolean? }
local MAG_SWAP = 0.45
local KINDS: { [string]: Kind } = {
	["P90"] = { Make = P90, In = MAG_SWAP },
	["Draco"] = { Make = Draco, In = MAG_SWAP },
	["Ruger 10/22"] = { Make = Ruger, In = MAG_SWAP },
	["S&W 500"] = { Make = Revolver, Out = 0.25, In = 0.7 },
	["Double Barrel"] = { Make = DoubleBarrel, Out = BreakOpen.EJECT, In = BreakOpen.SHOWN, Empties = true },
}

type Entry = {
	Tool: Instance, Kind: Kind, Draw: Draw?, Near: boolean, Queued: boolean,
	Added: { BasePart }, Watching: boolean,
	Count: number, Spent: number, Shots: number,
	Drawn: State?, Reload: { Held: State?, Stage: string }?,
	Links: { RBXScriptConnection },
}
local entries: { [Instance]: Entry } = {}


local function Near(tool: Instance): boolean
	local handle = tool:FindFirstChild("Handle") :: BasePart?
	if not handle or not tool:IsDescendantOf(workspace) then return false end
	if tool.Parent == LocalPlayer.Character then return true end
	local at = ((tool.Parent :: Instance):FindFirstChild("HumanoidRootPart") or handle) :: BasePart
	return (at.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < RANGE
end



local function SetNear(entry: Entry, near: boolean)
	if near and not entry.Near then
		for _, part in entry.Added do
			if part:IsDescendantOf(entry.Tool) then continue end
			for _, other in entry.Added do other:Destroy() end
			entry.Added, entry.Draw = {}, nil
			break
		end
	end
	entry.Near = near
end

local Soon: (entry: Entry) -> ()

local function Refresh(entry: Entry)
	local tool = entry.Tool
	if not tool:IsDescendantOf(workspace) then return end
	local ammo, reserve = tool:FindFirstChild("Ammo") :: IntValue?, tool:FindFirstChild("ReserveAmmo") :: IntValue?
	local handle = tool:FindFirstChild("Handle") :: BasePart?
	local left: number?, size: number? = tool:GetAttribute("Rounds"), tool:GetAttribute("MagSize")
	if tool:IsA("Tool") then
		local settings = GunMods.For(tool)
		left, size = ammo and ammo.Value, settings and settings.MagSize
	end
	if not (left and size and handle) then return end
	local shots = tool:GetAttribute("ShotCount") or 0
	local chambered = tool:GetAttribute("Chambered") == true and not GunTiming.NoChamber(tool)
	if not entry.Draw then
		if not entry.Near then return end
		local draw = entry.Kind.Make(tool, handle)
		if not draw then return end
		entry.Draw = draw
		for _, part in tool:GetDescendants() do
			if part:GetAttribute("AddedRound") then table.insert(entry.Added, part :: BasePart) end
		end
		tool:SetAttribute("RoundsMade", true)
	end
	if not entry.Watching then
		entry.Watching = true
		entry.Count = left
		entry.Spent = if left == 0 and tool:GetAttribute("Chambered") == false then 0 else math.max(size - left, 0)
		for _, count in { ammo, reserve } do table.insert(entry.Links, count.Changed:Connect(function() Soon(entry) end)) end
	end
	if left > entry.Count then entry.Reload = nil end
	entry.Spent = MagRounds.Spent(entry.Spent, entry.Count, left, shots > entry.Shots, size)
	entry.Count, entry.Shots = left, shots

	local state = { Live = left, InMag = MagRounds.InMagazine(left, chambered), Spent = entry.Spent, Size = size }
	local reload = entry.Reload
	if reload and reload.Stage == "old" then
		state = reload.Held or state
	elseif reload and reload.Stage == "out" then
		local kept = if entry.Kind.Empties and reload.Held then math.min(reload.Held.Live, left) else 0
		state = { Live = kept, InMag = kept, Spent = 0, Size = size }
	elseif reload then
		local after = if AmmoTypes.Infinite(tool) then size else MagRounds.After(left, if reserve then reserve.Value else 0, size)
		state = { Live = after, InMag = MagRounds.InMagazine(after, chambered), Spent = 0, Size = size }
	end
	entry.Drawn = state
	if entry.Draw then entry.Draw(state, entry.Near) end
end


function Soon(entry)
	if entry.Queued then return end
	entry.Queued = true
	task.defer(function()
		entry.Queued = false
		if entries[entry.Tool] == entry then Refresh(entry) end
	end)
end


local function WatchReload(entry: Entry, attribute: string, mine: boolean)
	local tool = entry.Tool
	table.insert(entry.Links, tool:GetAttributeChangedSignal(attribute):Connect(function()
		if (tool.Parent == LocalPlayer.Character) ~= mine then return end
		local finish = tool:GetAttribute(attribute)
		local left = if type(finish) == "number" then finish - workspace:GetServerTimeNow() else 0
		if not (left > 0) then
			entry.Reload = nil
			Soon(entry)
			return
		end
		if AmmoTypes.ShellFed(tool) then
			entry.Spent = 0
			Soon(entry)
			return
		end
		local length: number = tool:GetAttribute("ReloadSeconds") or GunTiming.RELOAD
		local held = entry.Drawn
		local kept = if mine and entry.Kind.Empties then tool:GetAttribute("LocalKept") else nil
		if held and kept and kept < held.Live then
			held = { Live = kept, InMag = kept, Spent = held.Spent + held.Live - kept, Size = held.Size }
		end
		local job = { Held = held, Stage = "old" }
		entry.Reload = job
		local function At(share: number, stage: string)
			task.delay(math.max(left - length * (1 - share), 0), function()
				if entry.Reload ~= job then return end
				job.Stage = stage
				if stage == "out" and entry.Kind.Empties and entry.Near and job.Held then ThrowShells(tool :: Tool, job.Held) end
				Soon(entry)
			end)
		end
		if entry.Kind.Out then At(entry.Kind.Out, "out") end
		At(entry.Kind.In, "new")
		task.delay(left + LAG, function()
			if entry.Reload ~= job then return end
			entry.Reload = nil
			Soon(entry)
		end)
	end))
end

local function Track(tool: Instance)
	if entries[tool] then return end
	local kind = KINDS[string.match((tool:GetAttribute("SaveId") or tool.Name) .. " - ", "^(.-) %- ")]
	if not kind then return end
	local entry: Entry = {
		Tool = tool, Kind = kind, Draw = nil, Near = Near(tool), Queued = false, Added = {}, Watching = false,
		Count = 0, Spent = 0, Shots = tool:GetAttribute("ShotCount") or 0, Drawn = nil, Reload = nil,
		Links = {},
	}
	entries[tool] = entry
	WatchReload(entry, "LocalReloadEnd", true)
	WatchReload(entry, "ReloadEnd", false)
	table.insert(entry.Links, tool:GetAttributeChangedSignal("Chambered"):Connect(function() Soon(entry) end))
	table.insert(entry.Links, tool.AncestryChanged:Connect(function()
		entry.Reload = nil
		SetNear(entry, Near(tool))
		Soon(entry)
	end))
	Soon(entry)
end



local function Forget(tool: Instance)
	local entry = entries[tool]
	if not entry then return end
	entries[tool] = nil
	entry.Reload = nil
	for _, link in entry.Links do link:Disconnect() end
	for _, part in entry.Added do part:Destroy() end
end

for _, tag in { "Gun", "DroppedGun" } do
	for _, tool in CollectionService:GetTagged(tag) do Track(tool) end
	CollectionService:GetInstanceAddedSignal(tag):Connect(Track)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(Forget)
end

while true do
	task.wait(0.5)
	for tool, entry in entries do
		local near = Near(tool)
		if near == entry.Near and (entry.Draw or not near) then continue end
		SetNear(entry, near)
		Soon(entry)
	end
end
