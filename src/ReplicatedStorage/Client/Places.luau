
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ATMConfig = require(ReplicatedStorage:WaitForChild("ATMConfig"))
local MapMarkers = require(script.Parent:WaitForChild("MapMarkers"))

local player = Players.LocalPlayer
local MapData = ReplicatedStorage:WaitForChild("MapData")
local Markers = MapData:WaitForChild("Markers")

local Places = {}



function Places.Nearest(kind: string?, label: string?, ok: ((Vector2, Instance) -> boolean)?): Vector2?
	local here = MapMarkers.Here()
	if not here then return nil end
	local best, bestD = nil, math.huge
	for _, marker in Markers:GetChildren() do
		if (not kind or marker:GetAttribute("Kind") == kind) and not marker:GetAttribute("Broken") and (not label or string.find(string.lower(marker:GetAttribute("Label")), label, 1, true)) then
			local pos = MapMarkers.Door(marker)
			local d = (pos - Vector2.new(here.X, here.Z)).Magnitude
			if d < bestD and (not ok or ok(pos, marker)) then best, bestD = pos, d end
		end
	end
	return best
end


function Places.DoorOf(kind: string, spot: Vector3?): Vector2?
	local best, bestD = nil, math.huge
	for _, marker in if spot then Markers:GetChildren() else {} do
		if marker:GetAttribute("Kind") ~= kind then continue end
		local at = MapMarkers.Door(marker)
		local d = (at - Vector2.new((spot :: Vector3).X, (spot :: Vector3).Z)).Magnitude
		if d < bestD then best, bestD = at, d end
	end
	return best
end



Places.Goal = nil :: string?
function Places.RouteTo(at: Vector2, guided: boolean?, goal: string?, reach: number?)
	Places.Goal = goal
	if guided then player:SetAttribute("GuidedRoute", true) end
	player.PlayerScripts:WaitForChild("MapClient"):WaitForChild("SetWaypoint"):Fire(at, reach, guided)
end


function Places.PayATM(): Vector2?
	local function Spot(marker: Instance): ATMConfig.Spot return { X = marker:GetAttribute("X"), Z = marker:GetAttribute("Z") } :: any end
	local working = {}
	for _, marker in Markers:GetChildren() do
		if marker:GetAttribute("Kind") == "ATM" and not marker:GetAttribute("Broken") then table.insert(working, Spot(marker)) end
	end
	local last = player:GetAttribute("PayLast") or ""
	return Places.Nearest("ATM", nil, function(_, marker) return ATMConfig.Pays(last, Spot(marker), working) end)
end
function Places.RoutePay(): boolean
	local at = Places.PayATM()
	if at then Places.RouteTo(at) end
	return at ~= nil
end


function Places.Route(kind: string, label: string?): boolean
	local at = Places.Nearest(kind, label)
	if at then Places.RouteTo(at) end
	return at ~= nil
end


function Places.Clear()
	player.PlayerScripts:WaitForChild("MapClient"):WaitForChild("SetWaypoint"):Fire(nil)
end

return Places
