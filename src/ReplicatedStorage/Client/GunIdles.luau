--!strict


local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Client = script.Parent

local BoltReload = require(Client:WaitForChild("BoltReload"))
local BreakOpen = require(Client:WaitForChild("BreakOpen"))
local GunTiming = require(ReplicatedStorage:WaitForChild("GunTiming"))
local HeavyArmour = require(ReplicatedStorage:WaitForChild("HeavyArmour"))
local IdleActs = require(Client:WaitForChild("IdleActs"))
local ShellLoad = require(Client:WaitForChild("ShellLoad"))

local GunIdles = {}

local V = Vector3.new
local STOP = 0.12
local STOOD = 2.5
local WALK = 2


local HEAVY = { M249 = true, MG42 = true, M240 = true, ["BFG-50"] = true }
local NO_MAG = { ["M1 Garand"] = true, ["Flare Gun"] = true, ["S&W 500"] = true }
local LONG_LEAST, LONG_MOST = 2.4, 7.4
local HIP_LEAST, HIP_MOST, HIP_MUZZLE = 1.1, 2.2, 5


function GunIdles.Has(tool: Tool, character: Model?, butt: number, muzzle: number): { [string]: boolean }?
	local base = string.match((tool:GetAttribute("SaveId") or tool.Name) .. " - ", "^(.-) %- ")
	if base == "Minigun" then return nil end
	local handle = tool:FindFirstChild("Handle")
	local slide = handle and handle:FindFirstChild("Slide")
	local cycle, breaks = GunTiming.Cycle(tool), BreakOpen.Of(tool)
	local armour = HeavyArmour.Worn(character)
	local lit = false
	for _, item in if tool:GetAttribute("RailOff") then {} else tool:GetDescendants() do lit = lit or item:HasTag("GunEmitter") end
	return {
		Pistol = tool:GetAttribute("Hold") ~= "Rifle",
		Heavy = HEAVY[base] == true,
		Lit = lit,
		Slide = not cycle and not breaks and not GunTiming.NoChamber(tool) and not tool:GetAttribute("SlideLocked") and slide ~= nil and slide:IsA("Motor6D"),
		Mag = not cycle and not breaks and not NO_MAG[base] and not BoltReload.Of(tool) and not ShellLoad.Tube(tool) and not tool:GetAttribute("TopMag"),
		Clear = not armour and not string.find((tool:GetAttribute("SaveId") or tool.Name), "Drum"),
		Long = not armour and muzzle >= LONG_LEAST and muzzle <= LONG_MOST,
		Stock = not armour and butt >= HIP_LEAST and butt <= HIP_MOST and muzzle <= HIP_MUZZLE,
	}
end




function GunIdles.Step(state: any, tool: Tool, who: number, speed: number, busy: boolean, dt: number, Has: () -> { [string]: boolean }?)
	local clock = workspace:GetServerTimeNow()
	if busy or not state.Quiet then state.Quiet = clock end
	if speed > WALK or not state.Moved then state.Moved = clock end
	state.Going = state.Going or IdleActs.New()
	state.Pick = state.Pick or function()
		local has = if workspace:GetServerTimeNow() - state.Moved >= STOOD then Has() else nil
		return if has then IdleActs.GunFor(has) else {}
	end
	local act, at = IdleActs.Step(state.Going, who, clock, state.Quiet, IdleActs.GUN_WAIT, state.Pick)
	if act then
		state.Act, state.ActTime, state.ActKeep = act, at, 1
	elseif state.Act then
		state.ActKeep -= dt / STOP
		if state.ActKeep <= 0 then state.Act = nil end
	end
	local from, to, u = nil, nil, 0
	if state.Act then from, to, u = IdleActs.Between(state.Act, state.ActTime) end
	local open = IdleActs.Number(from, to, u, "Slide") * (state.ActKeep or 0)
	IdleActs.Open[tool] = if state.Act and open > 0.01 then open else nil
end


function GunIdles.Stop(state: any, tool: Tool)
	state.Act, state.ActKeep, state.Quiet = nil, 0, workspace:GetServerTimeNow()
	if state.Going then state.Going.Act = nil end
	IdleActs.Open[tool], IdleActs.Up[tool] = nil, nil
end




local SHOULDER_HAND, SHOULDER_ON = V(1.32, -0.12, -1.42), V(1.34, 1.38, 0)
local HIP_BUTT, HIP_WAY = V(1.12, -0.86, -0.62), V(0.1, 0.86, -0.5).Unit
local AHEAD = -1.5
local BREATH, BREATH_RATE = 0.022, 1.7


local function Pose(third: any, butt: number, width: number, ahead: boolean): (Vector3, Vector3, Vector3)
	if third.On == "Shoulder" then
		local out = V((width - 1) * 2.2, 0, 0)
		local hand, on = SHOULDER_HAND + out, SHOULDER_ON + out
		local barrel = (on - hand).Unit
		return hand, barrel, V(0, -barrel.Z, barrel.Y).Unit
	elseif third.On == "Hip" then
		return HIP_BUTT + V((width - 1) * 2.2, 0, 0) + HIP_WAY * butt, HIP_WAY, V(0, 0.5, 0.86).Unit
	end
	local hand = third.Hand
	if hand.X > 1 then hand += V(width - 1, 0, 0) end
	if ahead then hand = V(hand.X, hand.Y, math.min(hand.Z, AHEAD)) end
	return hand, third.Barrel, third.Top
end


function GunIdles.Gun(state: any, plain: CFrame, rightHand: Vector3, butt: number, scale: number, width: number, armour: boolean, Frame: (any, Vector3) -> CFrame): CFrame
	local from, to, u = IdleActs.Between(state.Act, state.ActTime)
	local grip = CFrame.new(rightHand)
	local stock = V(0, 0, -butt)
	local bedded = (plain * grip * stock).Z - math.max(width - 1, 0) * 0.6 * scale
	local function At(key: any): CFrame
		if not key then return plain * grip end
		local hand, barrel, top = Pose(key.Third, butt / scale, width, armour)
		local at = Frame({ Hand = hand, Barrel = barrel, Top = top }, rightHand) * grip

		local over = (at * stock).Z - bedded + (key.Third.Out or 0) * scale
		if not key.Third.On and over > 0 then at += V(0, 0, -over) end
		return at
	end
	local held = At(from):Lerp(At(to), u)
	local away = (if from then 1 - u else 0) + (if to then u else 0)
	held += Vector3.yAxis * BREATH * scale * math.sin(state.ActTime * BREATH_RATE) * away
	return (plain * grip):Lerp(held, state.ActKeep) * grip:Inverse()
end


local function Share(state: any, from: any, to: any, u: number, name: string, value: any): number
	return ((if from and from[name] == value then 1 - u else 0) + (if to and to[name] == value then u else 0)) * state.ActKeep
end



function GunIdles.Hands(state: any, gun: CFrame, rest: Vector3, rightHand: Vector3, leftHand: Vector3, rifle: boolean): (Vector3, number, number)
	local from, to, u = IdleActs.Between(state.Act, state.ActTime)
	local slide, mag = Share(state, from, to, u, "Left", "Slide"), Share(state, from, to, u, "Left", "Mag")
	local open = IdleActs.Number(from, to, u, "Slide")
	local at = rest
	if slide > 0 then at = at:Lerp(gun * V(-0.35, 0, rightHand.Z + (if rifle then 0.35 else -0.15) - 0.22 * open), slide) end
	if mag > 0 then at = at:Lerp(gun * V(0.7 + 0.5 * IdleActs.Number(from, to, u, "Mag"), 0, if rifle then (rightHand.Z + leftHand.Z) / 2 else rightHand.Z), mag) end
	return at, Share(state, from, to, u, "Left", "Off"), Share(state, from, to, u, "Hang", true)
end


function GunIdles.Head(state: any, neck: any)
	local from, to, u = IdleActs.Between(state.Act, state.ActTime)
	IdleActs.Look(neck, IdleActs.Head(from, to, u), IdleActs.Number(from, to, u, "Watch"), state.ActKeep)
end



function GunIdles.First(state: any, gun: CFrame, grip: Vector3, size: number, amount: number): CFrame
	local from, to, u = IdleActs.Between(state.Act, state.ActTime)
	local shift, turn = IdleActs.First(from, to, u)
	amount *= state.ActKeep
	if GuiService.ReducedMotionEnabled then amount *= 0.25 end
	return CFrame.new(grip + shift * amount / size) * CFrame.Angles(turn.X * amount, turn.Y * amount, turn.Z * amount) * CFrame.new(-grip) * gun
end



function GunIdles.FirstHand(state: any): (number, number, number, number, number)
	local from, to, u = IdleActs.Between(state.Act, state.ActTime)
	return Share(state, from, to, u, "Left", "Slide"), Share(state, from, to, u, "Left", "Mag"), Share(state, from, to, u, "Left", "Off"),
		IdleActs.Number(from, to, u, "Slide") * state.ActKeep, IdleActs.Number(from, to, u, "Mag") * state.ActKeep
end

return GunIdles
