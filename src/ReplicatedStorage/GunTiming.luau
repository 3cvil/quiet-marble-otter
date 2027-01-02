





local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local AdminRanks = require(ReplicatedStorage:WaitForChild("AdminRanks"))
local HeavyArmour = require(ReplicatedStorage:WaitForChild("HeavyArmour"))

local GunTiming = {}

GunTiming.RACK = 0.55
GunTiming.RELOAD = 1.6
GunTiming.LEVER_DELAY = 0.12

local bases: { [string]: string } = {}
local function Base(tool: Instance): string
	local name = tool:GetAttribute("SaveId") or tool.Name
	bases[name] = bases[name] or string.match(name .. " - ", "^(.-) %- ")
	return bases[name]
end



type Marks = { Grab: number, Back: number, Release: number, Home: number }
GunTiming.Marks = {
	Hand = { Grab = 0.22, Back = 0.56, Release = 0.64, Home = 0.73 },
	Pump = { Grab = 0.48, Back = 0.56, Release = 0.68, Home = 0.8 },
	Bolt = { Grab = 0.1, Back = 0.4, Release = 0.7, Home = 0.86 },
	Lever = { Grab = 0, Back = 0.4, Release = 0.7, Home = 0.86 },
} :: { [string]: Marks }
local WORKED = { Shockwave = "Pump", ["Sawed-Off 870"] = "Pump", ["Remington 700"] = "Bolt" }


function GunTiming.Cycle(tool: Instance): string?
	return if tool:GetAttribute("LeverAction") then "Lever" else WORKED[Base(tool)]
end

function GunTiming.RackKind(tool: Instance): string
	return GunTiming.Cycle(tool) or if Base(tool) == "BFG-50" then "Bolt" else "Hand"
end

function GunTiming.SlideOpen(share: number, kind: string): number
	local marks = GunTiming.Marks[kind]
	if share <= marks.Grab or share >= marks.Home then return 0 end
	if share < marks.Back then return ((share - marks.Grab) / (marks.Back - marks.Grab)) ^ 1.6 end
	return if share <= marks.Release then 1 else 1 - (share - marks.Release) / (marks.Home - marks.Release)
end


local NO_CHAMBER = { Minigun = true, M240 = true, ["Flare Gun"] = true, ["Double Barrel"] = true, ["S&W 500"] = true }
function GunTiming.NoChamber(tool: Instance): boolean
	return NO_CHAMBER[(tool:GetAttribute("SaveId") or tool.Name)] == true
end


function GunTiming.BoltShut(tool: Instance): boolean
	return Base(tool) == "Remington 700"
end


function GunTiming.Load(player: Player, seconds: number): number
	return if player:GetAttribute("AdminFastReload") then AdminRanks.FAST_RELOAD else seconds
end


function GunTiming.Reload(player: Player, seconds: number?): number
	return GunTiming.Load(player, (seconds or GunTiming.RELOAD) * HeavyArmour.Scale(player.Character, "RELOAD"))
end



local LATE = 0.1
function GunTiming.NextShell(finish: number, now: number, seconds: number): number
	return math.max(finish, now - LATE) + seconds
end



function GunTiming.ShotGap(player: Player, settings, firemode: string): number?
	local rpm = settings.FireRates and settings.FireRates[firemode]
	if not rpm then return nil end
	return 60 / rpm / (if player:GetAttribute("AdminRapidFire") then AdminRanks.RAPID_FIRE else 1)
end



function GunTiming.Now(character: Instance?): number
	return character and character:GetAttribute("ReplayClock") or workspace:GetServerTimeNow()
end

local function Progress(tool: Instance, finish: unknown, length: number): number?
	if type(finish) ~= "number" then return nil end
	local left = finish - GunTiming.Now(tool.Parent)
	if left <= 0 or left > length then return nil end
	return 1 - left / length
end


function GunTiming.ReloadProgress(tool: Instance, isLocal: boolean): number?
	local finish = tool:GetAttribute(if isLocal then "LocalReloadEnd" else "ReloadEnd")
	return Progress(tool, finish, tool:GetAttribute("ReloadSeconds") or GunTiming.RELOAD)
end


local STUDIO = RunService:IsStudio()
function GunTiming.Frozen(): number?
	local at = STUDIO and workspace:GetAttribute("StudioDrawPose")
	return if type(at) == "number" then at else nil
end



function GunTiming.RackClock(tool: Instance, isLocal: boolean): number?
	local frozen = GunTiming.Frozen()
	if frozen then return frozen end
	local finish = tool:GetAttribute(if isLocal then "LocalRackEnd" else "RackEnd")
	return if type(finish) == "number" then GunTiming.Now(tool.Parent) - finish + GunTiming.RACK else nil
end


function GunTiming.RackProgress(tool: Instance, isLocal: boolean): number?
	local clock = GunTiming.RackClock(tool, isLocal)
	return if clock and clock >= 0 and clock < GunTiming.RACK then clock / GunTiming.RACK else nil
end

return GunTiming
