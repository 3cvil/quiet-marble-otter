--!strict


local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DroneFlight = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("DroneFlight"))

local Parcels = {}

export type Parcel = {
	Key: string,
	Name: string,
	N: number?,
	Id: number,
	L: number, A: number, R: number, E: number,
	F: { number }, D: { number },
	At: boolean,
}

local player = Players.LocalPlayer
local list: { Parcel } = {}
local listening: { () -> () } = {}

local function Read()
	local text = player:GetAttribute("Parcels")
	local ok, read = pcall(function() return if type(text) == "string" then HttpService:JSONDecode(text) else {} end)
	list = if ok then read else {}
	for _, run in listening do task.spawn(run) end
end

function Parcels.List(): { Parcel } return list end
function Parcels.Changed(run: () -> ()) table.insert(listening, run) end

function Parcels.Find(key: string): Parcel?
	for _, parcel in list do
		if parcel.Key == key then return parcel end
	end
	return nil
end

function Parcels.Left(parcel: Parcel): number
	return math.max(math.ceil(parcel.E - workspace:GetServerTimeNow()), 0)
end
Parcels.Stages = { "Packed", "In the air", "Dropping", "At your door" }
function Parcels.Stage(parcel: Parcel): number
	local now = workspace:GetServerTimeNow()
	return if parcel.At then 4 elseif now < parcel.L then 1 elseif now < parcel.R then 2 else 3
end

function Parcels.Share(parcel: Parcel): number
	local now, stage = workspace:GetServerTimeNow(), Parcels.Stage(parcel)
	if stage == 1 then return math.clamp(1 - (parcel.L - now) / DroneFlight.PACK, 0, 1) end
	if stage == 4 then return 1 end
	local from, to = if stage == 2 then parcel.L else parcel.R, if stage == 2 then parcel.R else parcel.E
	return math.clamp((now - from) / math.max(to - from, 1), 0, 1)
end

function Parcels.Gone(parcel: Parcel): number
	local studs = math.sqrt((parcel.D[1] - parcel.F[1]) ^ 2 + (parcel.D[2] - parcel.F[2]) ^ 2)
	return if parcel.At then 1 else (DroneFlight.Along(studs, workspace:GetServerTimeNow() - parcel.A))
end

function Parcels.Drone(parcel: Parcel): (Vector2?, boolean)
	local from, to = Vector2.new(parcel.F[1], parcel.F[2]), Vector2.new(parcel.D[1], parcel.D[2])
	local past = workspace:GetServerTimeNow() - parcel.R
	local home = past > DroneFlight.HOVER
	local at = parcel.R - math.abs(past)
	if at < parcel.L then return nil, home end
	return from:Lerp(to, (DroneFlight.Along((to - from).Magnitude, at - parcel.A))), home
end


function Parcels.Clock(seconds: number): string
	return ("%d:%02d"):format(seconds // 60, seconds % 60)
end

player:GetAttributeChangedSignal("Parcels"):Connect(Read)
Read()


local function Sort(box: Instance)
	local mine: Parcel? = nil
	for _, parcel in list do if parcel.Id == box:GetAttribute("Flight") then mine = parcel end end
	for _, prompt in box:GetChildren() do
		if not prompt:IsA("ProximityPrompt") then continue end
		prompt.Enabled = if prompt.Name == "ParcelPrompt" then mine ~= nil else mine == nil and not box:GetAttribute("Busy")
		if mine then prompt.ObjectText = mine.Name end
	end
end
local function Watch(box: Instance)
	Sort(box)
	box.ChildAdded:Connect(function() Sort(box) end)
	box:GetAttributeChangedSignal("Busy"):Connect(function() Sort(box) end)
end
CollectionService:GetInstanceAddedSignal("Parcel"):Connect(Watch)
for _, box in CollectionService:GetTagged("Parcel") do Watch(box) end
Parcels.Changed(function() for _, box in CollectionService:GetTagged("Parcel") do Sort(box) end end)

return Parcels
