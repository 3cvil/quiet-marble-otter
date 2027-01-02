--!strict





local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Fades = {}

local TAG = "Fading"
local PHONE = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
local RANGE = if PHONE then 180 else 350
local MOST = if PHONE then 900 else 2500
local STEP = if PHONE then 1 / 20 else 1 / 30
local FRESH = 0.75
local CLEAR = 0.99
local STUCK = 5

type Item = { Thing: any, Key: string, Was: any, Put: any, Again: number }
type Fade = { Thing: Instance, Out: boolean, Lasts: number, From: number, At: number, Items: { Item }, Known: { [Instance]: boolean }, Shown: number, Link: RBXScriptConnection?, Settled: boolean }
local fades: { [Instance]: Fade } = {}
local count = 0
local also: { (thing: Instance) -> { Instance }? } = {}


local function KeyOf(thing: any): string?
	if thing:IsA("BasePart") and thing.Transparency >= 1 then
		return nil
	elseif thing:IsA("BasePart") or thing:IsA("Decal") or thing:IsA("ParticleEmitter") or thing:IsA("Beam") or thing:IsA("Trail") then
		return if thing.LocalTransparencyModifier < CLEAR then "LocalTransparencyModifier" else nil
	elseif thing:IsA("Light") then
		return "Brightness"
	elseif thing:IsA("SurfaceGui") or thing:IsA("BillboardGui") then
		return if thing.Enabled then "Enabled" else nil
	end
	return nil
end

local function Set(item: Item, shown: number)
	local thing, key, was = item.Thing, item.Key, item.Was
	local new: any
	if key == "LocalTransparencyModifier" then
		new = math.min(1 - (1 - was) * shown, CLEAR)
	elseif key == "Brightness" then
		new = was * shown
	else
		new = shown >= 0.5
	end
	thing[key] = new
	item.Put = thing[key]
end

local function Take(fade: Fade, thing: any)
	if fade.Known[thing] then return end
	local key = KeyOf(thing)
	if not key or count >= MOST then return end
	fade.Known[thing] = true
	local function Add(what: string)
		local item: Item = { Thing = thing, Key = what, Was = thing[what], Put = nil, Again = 0 }
		Set(item, fade.Shown)
		table.insert(fade.Items, item)
		count += 1
	end
	Add(key)
	if thing:IsA("BasePart") and thing.CastShadow then Add("CastShadow") end
end

local function Show(fade: Fade, shown: number)
	fade.Shown = shown
	local items = fade.Items
	for i = #items, 1, -1 do
		local item = items[i]
		if item.Thing[item.Key] == item.Put then
			Set(item, shown)
		elseif fade.Out and item.Key == "LocalTransparencyModifier" and item.Again < 3 and item.Thing[item.Key] < item.Put then

			item.Was, item.Again = item.Thing[item.Key], item.Again + 1
			Set(item, shown)
		else
			items[i] = items[#items]
			items[#items] = nil
			count -= 1
		end
	end
end


local function Restore(fade: Fade)
	for _, item in fade.Items do
		if item.Thing[item.Key] == item.Put then item.Thing[item.Key] = item.Was end
	end
	count -= #fade.Items
	table.clear(fade.Items)
	if fade.Link then fade.Link:Disconnect() end
	fade.Link, fade.Settled = nil, true
end

local function Stop(thing: Instance)
	local fade = fades[thing]
	if not fade then return end
	fades[thing] = nil
	Restore(fade)
end

local stepping: RBXScriptConnection? = nil
local since = 0
local function Step(dt: number)
	since += dt
	if since < STEP then return end
	since = 0
	local now, busy = os.clock(), false
	for _, fade in fades do
		if fade.Settled then continue end
		busy = true
		local done = (now - fade.From) / fade.Lasts
		if done >= 1 and (not fade.Out or now - fade.From > fade.Lasts + STUCK) then
			Restore(fade)
			continue
		end
		for _, More in also do
			for _, thing in More(fade.Thing) or {} do Take(fade, thing) end
		end
		done = math.clamp(done, 0, 1)
		Show(fade, if fade.Out then 1 - done else done)
	end
	if busy or not stepping then return end
	stepping:Disconnect()
	stepping = nil
end

local function Begin(thing: Instance)
	local lasts, at = thing:GetAttribute("FadeFor"), thing:GetAttribute("FadeAt")
	if type(lasts) ~= "number" or type(at) ~= "number" then return end
	local old = fades[thing]
	if old and old.At == at then return end
	Stop(thing)
	local out, long = lasts < 0, math.abs(lasts)
	if not (long > 0) or not thing:IsDescendantOf(Workspace) then return end
	local age = Workspace:GetServerTimeNow() - at
	if age < FRESH then age = 0 end
	if not out and not (age < long) then return end
	local camera = Workspace.CurrentCamera
	if not camera then return end
	local function Near(at: PVInstance): boolean
		return (at:GetPivot().Position - camera.CFrame.Position).Magnitude <= RANGE
	end

	local empty = thing:IsA("Model") and not thing:FindFirstChildWhichIsA("BasePart", true)
	if not empty and thing:IsA("PVInstance") and not Near(thing) then return end
	local inside = { thing }
	for _, part in thing:GetDescendants() do
		if KeyOf(part) then table.insert(inside, part) end
	end
	if count + #inside > MOST then return end
	local fade: Fade = { Thing = thing, Out = out, Lasts = long, From = os.clock() - age, At = at, Items = {}, Known = {}, Shown = 0, Settled = false }
	local done = math.clamp(age / long, 0, 1)
	fade.Shown = if out then 1 - done else done
	fades[thing] = fade
	fade.Link = thing.DescendantAdded:Connect(function(new)
		if empty and new:IsA("BasePart") then
			empty = false
			if not Near(new) then return Stop(thing) end
		end
		Take(fade, new)
	end)
	for _, part in inside do Take(fade, part) end
	if not stepping then
		since = 0
		stepping = RunService.Heartbeat:Connect(Step)
	end
end


function Fades.Also(find: (thing: Instance) -> { Instance }?)
	table.insert(also, find)
end

local started = false
function Fades.Start()
	if started then return end
	started = true
	local watching: { [Instance]: RBXScriptConnection } = {}
	local function Tagged(thing: Instance)
		if watching[thing] then watching[thing]:Disconnect() end
		watching[thing] = thing:GetAttributeChangedSignal("FadeAt"):Connect(function() Begin(thing) end)
		Begin(thing)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(Tagged)

	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(thing)
		if watching[thing] then watching[thing]:Disconnect() end
		watching[thing] = nil
		Stop(thing)
	end)
	for _, thing in CollectionService:GetTagged(TAG) do Tagged(thing) end
end

return Fades
