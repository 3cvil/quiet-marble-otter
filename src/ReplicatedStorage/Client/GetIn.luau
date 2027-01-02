--!strict



local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CarExit = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CarExit"))

local GetIn = {}
GetIn.Below = { ["Left Leg"] = true, ["Right Leg"] = true, HumanoidRootPart = true }

local STUDIO = RunService:IsStudio()
local SEEN = 110
local FROM = 13
local ROLLING = 14
local WALK = 13
local WALK_MOST = 0.34
local IN, OUT = 0.55, 0.5
local OUT_DOOR = 0.7
local CLEAR = 0.6
local ON, OFF = 0.5, 0.42
local BESIDE = 1.25
local DOOR_OPEN = math.rad(58)
local BEHIND_DOOR = 1.9
local LEFT_BEHIND = 2.8
local DOOR_TIME = 0.17
local LIMBS = { "Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
local JOINTS: { [string]: string } = { ["Head"] = "Neck", ["Left Arm"] = "Left Shoulder", ["Right Arm"] = "Right Shoulder", ["Left Leg"] = "Left Hip", ["Right Leg"] = "Right Hip" }

type Frames = { [string]: CFrame }
type Door = { Parts: { { Part: BasePart, Was: BasePart, At: CFrame } }, Hinge: CFrame, Side: number }
type Move = {
	Character: Model, Humanoid: Humanoid, Copy: Model, Pieces: { { Part: BasePart, Limb: string, At: CFrame } }, Real: { any },
	Chassis: BasePart, Car: Model, Bike: boolean, Upright: boolean, In: boolean, Seat: BasePart,
	From: CFrame, Limbs: Frames, Rest: Frames, Pivots: { [string]: Vector3 }, Side: number, Beside: CFrame, Walk: number, Last: number, Began: number, Door: Door?, Scale: number, Opened: boolean?, Closed: boolean?,
}
local moves: { [Model]: Move } = {}
local seen: { [Model]: Frames } = {}

local function Smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function Hump(x: number, a: number, b: number): number
	return math.sin(math.clamp((x - a) / (b - a), 0, 1) * math.pi)
end

local function Read(character: Model): Frames?
	local torso = character:FindFirstChild("Torso")
	if not (torso and torso:IsA("BasePart")) then return nil end
	local frames: Frames = { Torso = torso.CFrame }
	for _, name in LIMBS do
		local limb = character:FindFirstChild(name)
		if name == "Torso" then continue end
		if not (limb and limb:IsA("BasePart")) then return nil end
		frames[name] = torso.CFrame:ToObjectSpace(limb.CFrame)
	end
	return frames
end


local function Sort(copy: Model): { { Part: BasePart, Limb: string, At: CFrame } }
	local joined: { [BasePart]: { BasePart } } = {}
	local function Join(a: BasePart?, b: BasePart?)
		if not a or not b then return end
		joined[a], joined[b] = joined[a] or {}, joined[b] or {}
		table.insert(joined[a], b)
		table.insert(joined[b], a)
	end
	for _, joint in copy:GetDescendants() do
		if joint:IsA("JointInstance") or joint:IsA("WeldConstraint") then Join(joint.Part0, joint.Part1) end
	end
	local pieces, owner, waiting = {}, {} :: { [BasePart]: BasePart }, {} :: { BasePart }
	for _, name in LIMBS do
		local limb = copy:FindFirstChild(name)
		if limb and limb:IsA("BasePart") then
			owner[limb] = limb
			table.insert(waiting, limb)
		end
	end
	local at = 1
	while waiting[at] do
		for _, other in joined[waiting[at]] or {} do
			if owner[other] or other.Name == "HumanoidRootPart" then continue end
			owner[other] = owner[waiting[at]]
			table.insert(waiting, other)
		end
		at += 1
	end
	for part, limb in owner do
		table.insert(pieces, { Part = part, Limb = limb.Name, At = limb.CFrame:ToObjectSpace(part.CFrame) })
	end
	return pieces
end

local function Copy(character: Model): (Model?, { any })
	local was = character.Archivable
	character.Archivable = true
	local copy: any = character:Clone()
	character.Archivable = was
	if not copy then return nil, {} end
	local pieces = Sort(copy)
	for _, object in copy:GetDescendants() do
		if object:IsA("BasePart") then
			object.Anchored, object.CanCollide, object.CanQuery, object.CanTouch = true, false, false, false
			object.CollisionGroup = "Viewmodel"
			object.LocalTransparencyModifier = 0
		elseif object:IsA("Humanoid") then
			object.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			object.BreakJointsOnDeath, object.EvaluateStateMachine = false, false
		elseif object:IsA("JointInstance") or object:IsA("WeldConstraint") or object:IsA("LuaSourceContainer") or object:IsA("LayerCollector")
			or object:IsA("Sound") or object:IsA("Constraint") or object:IsA("Animator") then
			object:Destroy()
		end
	end
	copy.Name = "GettingIn"
	return copy, pieces
end

local function Drawn(character: Model): { any }
	local parts = {}
	for _, object in character:GetDescendants() do
		if object:IsA("BasePart") or object:IsA("Decal") then table.insert(parts, object) end
	end
	return parts
end


local function DoorBy(car: Model, chassis: BasePart, seat: BasePart, side: number): Door?
	local along = chassis.CFrame:PointToObjectSpace(seat.Position).Z
	local best: Instance? = nil
	local hinge: Attachment? = nil
	local off = 3.2
	for _, name in if side < 0 then { "FLdoor", "RLdoor" } else { "FRdoor", "RRdoor" } do
		local door = car:FindFirstChild(name, true)
		local pin = door and door:FindFirstChild("DoorAttachment", true)
		if not (door and pin and pin:IsA("Attachment")) then continue end
		local away = math.abs(chassis.CFrame:PointToObjectSpace(pin.WorldPosition).Z + 2.2 - along)
		if away < off then best, hinge, off = door, pin, away end
	end
	if not best or not hinge then return nil end
	local parts = {}
	for _, part in best:GetDescendants() do
		if not part:IsA("BasePart") or part.Transparency >= 1 then continue end
		if part.LocalTransparencyModifier >= 1 or not part:IsDescendantOf(workspace) then return nil end
		table.insert(parts, part)
	end
	local pinned: Vector3 = chassis.CFrame:PointToObjectSpace((hinge :: Attachment).WorldPosition)
	local door: Door = { Parts = {}, Hinge = CFrame.new(pinned), Side = side }
	for _, part in parts do
		local copy = part:Clone()
		for _, object in copy:GetDescendants() do
			if not (object:IsA("SurfaceAppearance") or object:IsA("Decal") or object:IsA("DataModelMesh")) then object:Destroy() end
		end
		copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CanTouch, copy.LocalTransparencyModifier = true, false, false, false, 0
		copy.Parent = workspace.CurrentCamera
		table.insert(door.Parts, { Part = copy, Was = part, At = chassis.CFrame:ToObjectSpace(part.CFrame) })
	end
	return door
end

local function Shut(door: Door)
	for _, piece in door.Parts do
		piece.Part:Destroy()
		piece.Was.LocalTransparencyModifier = 0
	end
end

local function Stop(move: Move)
	if moves[move.Character] == move then moves[move.Character] = nil end
	move.Copy:Destroy()
	if move.Door then Shut(move.Door) end

	local car = CarExit.CarOf(move.Humanoid.SeatPart)
	local hidden = car ~= nil and not car:GetAttribute("Bike")
	local out = move.Character:GetAttribute("LeaningOut") == true
	for _, object in move.Real do object.LocalTransparencyModifier = if hidden and not (out and not GetIn.Below[object.Name]) then 1 else 0 end
end

local function Start(character: Model, humanoid: Humanoid, seat: BasePart, into: boolean)
	local old = moves[character]
	if old then Stop(old) end
	local car, chassis = CarExit.CarOf(seat)
	local stood = seen[character]
	if not (car and chassis and stood) or humanoid.Health <= 0 or character:GetAttribute("Downed") or character:GetAttribute("SwappingSeat") or car:GetAttribute("Wrecked") then return end
	if (tonumber(car:GetAttribute("FadeFor")) or 0) < 0 then return end
	local eye = workspace.CurrentCamera.CFrame.Position
	if (eye - seat.Position).Magnitude > SEEN or seat.AssemblyLinearVelocity.Magnitude > ROLLING or chassis.CFrame.UpVector.Y < 0.7 then return end
	if (stood.Torso.Position - seat.Position).Magnitude > FROM then return end
	local head = character:FindFirstChild("Head")
	if character == Players.LocalPlayer.Character and head and head:IsA("BasePart") and (eye - head.Position).Magnitude < 2 then return end
	local torso = character:FindFirstChild("Torso") :: BasePart
	local rest: Frames, pivots: { [string]: Vector3 } = {}, {}
	for limb, name in JOINTS do
		local joint = torso:FindFirstChild(name)
		if not (joint and joint:IsA("Motor6D")) then return end
		rest[limb], pivots[limb] = joint.C0 * joint.C1:Inverse(), joint.C0.Position
	end
	local bike = car:GetAttribute("Bike") == true
	local from = chassis.CFrame:ToObjectSpace(stood.Torso)
	local place = chassis.CFrame:PointToObjectSpace(seat.Position)
	local half = CarExit.Shape(car, chassis).Half
	local side = if math.abs(place.X) > 0.3 then math.sign(place.X) elseif seat:GetAttribute("ExitLeft") == true then -1 else 1
	if into and math.abs(from.X) > (if bike then 0.4 else half * 0.6) then side = math.sign(from.X) end
	local copy, pieces = Copy(character)
	if not copy then return end
	local door = if bike then nil else DoorBy(car, chassis, seat, side)

	local beside = CFrame.new(side * (half + BESIDE), from.Y, place.Z + (if door then BEHIND_DOOR else 0.7)) * CFrame.Angles(0, side * math.rad(38), 0)
	local walk = if not into or bike then 0 else math.min((beside.Position - from.Position).Magnitude / WALK, WALK_MOST)
	local move: Move = {
		Character = character, Humanoid = humanoid, Copy = copy, Pieces = pieces, Real = Drawn(character), Chassis = chassis, Car = car, Seat = seat, Bike = bike,
		Upright = car:GetAttribute("Upright") == true, In = into, From = from, Limbs = stood, Rest = rest, Pivots = pivots, Side = side, Beside = beside, Walk = walk,
		Last = if bike then (if into then ON else OFF) else walk + (if into then IN elseif door then OUT_DOOR else OUT), Began = os.clock(),
		Door = door, Scale = torso.Size.Y / 2,
	}
	moves[character] = move
	copy.Parent = workspace.CurrentCamera
end


local function Swing(move: Move, limb: string, forward: number, out: number): CFrame
	local pivot, side = CFrame.new(move.Pivots[limb]), if limb:sub(1, 1) == "L" then -1 else 1
	return pivot * CFrame.Angles(math.rad(forward), 0, math.rad(out) * side) * pivot:Inverse() * move.Rest[limb]
end


local function Inside(move: Move, t: number): number
	local e = (t - move.Walk) / (move.Last - move.Walk)
	if move.In then return e end
	return 1 - math.clamp(if move.Door then e / CLEAR else e, 0, 1)
end

local function Pose(move: Move, t: number, now: Frames): (CFrame, Frames)
	local car, side, scale = move.Chassis.CFrame, move.Side, move.Scale
	local near, far = if side < 0 then "Right" else "Left", if side < 0 then "Left" else "Right"
	local live = car:ToObjectSpace(now.Torso)
	local from, to = move.Limbs, now
	local limbs: Frames = {}
	if move.Bike then

		local e = t / move.Last
		local k = if move.In then e else 1 - e
		local s = Smooth(e)
		local body = move.From:Lerp(live, s) * CFrame.Angles(math.rad(-14) * Hump(k, 0, 1), 0, 0) + Vector3.yAxis * 0.45 * scale * Hump(k, 0.05, 1)
		for _, limb in { "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
			local arm = limb:find("Arm") ~= nil
			local turn = if arm then Smooth(if move.In then e / 0.6 else (e - 0.3) / 0.7) else s
			limbs[limb] = from[limb]:Lerp(to[limb], turn)
		end

		local over, stands = near .. " Leg", far .. " Leg"
		local lift = Hump(k, 0.05, 0.9)
		local up = if move.Upright then Swing(move, over, 62, 8) else Swing(move, over, -48, 58)
		limbs[over] = limbs[over]:Lerp(up, lift)
		limbs[stands] = limbs[stands]:Lerp(Swing(move, stands, 0, 3), Hump(k, 0, 0.8) * 0.7)
		return car * body, limbs
	end
	if t < move.Walk then

		local e = t / move.Walk
		local body = move.From:Lerp(move.Beside, Smooth(e))
		local far1 = (move.Beside.Position - move.From.Position).Magnitude
		local stride = math.sin(e * math.pi * math.max(1, math.round(far1 / 2.6))) * math.min(far1 * 9, 34) * Hump(e, -0.15, 1.05)
		limbs.Head = from.Head:Lerp(move.Rest.Head, e)
		limbs["Left Leg"], limbs["Right Leg"] = Swing(move, "Left Leg", stride, 2), Swing(move, "Right Leg", -stride, 2)
		limbs[near .. " Arm"] = from[near .. " Arm"]:Lerp(Swing(move, near .. " Arm", 58, 4), Smooth(e))
		limbs[far .. " Arm"] = Swing(move, far .. " Arm", stride * 0.7, 4)
		return car * body, limbs
	end
	local e = (t - move.Walk) / (move.Last - move.Walk)
	local k = Inside(move, t)

	local seat = if move.In then live else move.From
	local stand = move.Beside
	if not move.In then
		local behind = if move.Door then LEFT_BEHIND * (1 - Smooth((e - 0.76) / 0.24)) else 0
		stand = CFrame.new(live.Position + Vector3.zAxis * behind) * move.Beside.Rotation:Lerp(live.Rotation, Smooth((e - 0.6) / 0.4))
	end
	local body = stand:Lerp(seat, Smooth(k)) - Vector3.yAxis * 0.5 * scale * Hump(k, 0, 0.95)
	body *= CFrame.Angles(math.rad(-34) * Hump(k, 0, 1), 0, math.rad(12) * -side * Hump(k, 0, 1))
	local standing = if move.In then move.Rest else now
	local sat = if move.In then now else move.Limbs
	local settle = Smooth((k - 0.35) / 0.65)
	for _, limb in { "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do limbs[limb] = standing[limb]:Lerp(sat[limb], settle) end
	limbs[near .. " Leg"] = limbs[near .. " Leg"]:Lerp(Swing(move, near .. " Leg", 72, 10), Hump(k, 0, 0.9))
	limbs[far .. " Leg"] = limbs[far .. " Leg"]:Lerp(Swing(move, far .. " Leg", 48, 2), Hump(k, 0.35, 1))
	limbs[near .. " Arm"] = limbs[near .. " Arm"]:Lerp(Swing(move, near .. " Arm", 66, 12), Hump(k, -0.5, 0.9))
	limbs[far .. " Arm"] = limbs[far .. " Arm"]:Lerp(Swing(move, far .. " Arm", 14, 10), Hump(k, 0, 0.9))
	return car * body, limbs
end


local function Sound(move: Move, name: string)
	local audio = move.Chassis:FindFirstChild("Audio")
	local player = audio and audio:FindFirstChild(name, true)
	if not (player and player:IsA("AudioPlayer")) then return end
	player.TimePosition = 0
	player:Play()
end

local function Draw(move: Move)
	local t = os.clock() - move.Began
	local held = if STUDIO then workspace:GetAttribute("GetInAt") else nil
	if type(held) == "number" then t = held * move.Last end
	local character, now = move.Character, Read(move.Character)
	local gone = not now or not move.Chassis:IsDescendantOf(workspace) or not character:IsDescendantOf(workspace) or move.Humanoid.Health <= 0 or character:GetAttribute("Downed")
		or (move.Humanoid.SeatPart ~= nil) ~= move.In or ((now :: Frames).Torso.Position - move.Seat.Position).Magnitude > FROM
	if gone or t >= move.Last then
		Stop(move)
		return
	end
	local body, limbs = Pose(move, t, now :: Frames)

	local inside = Inside(move, t)
	local from, over = if move.Door then 0.72 else 0.3, if move.Door then 0.2 else 0.28
	local faded = if move.Bike then 0 else math.clamp((inside - from) / over, 0, 1)
	for _, piece in move.Pieces do
		piece.Part.CFrame = (if piece.Limb == "Torso" then body else body * limbs[piece.Limb]) * piece.At
		piece.Part.LocalTransparencyModifier = faded
	end
	for _, object in move.Real do object.LocalTransparencyModifier = 1 end
	if move.Bike then return end
	local opens, shuts = if move.In then math.max(move.Walk - DOOR_TIME * 0.6, 0) else 0, if not move.In and move.Door then move.Last * CLEAR else move.Last - DOOR_TIME
	if t >= opens and not move.Opened then
		move.Opened = true
		Sound(move, "DoorOpenPlayer")
	end
	if t >= shuts and not move.Closed then
		move.Closed = true
		Sound(move, "DoorClosePlayer")
	end
	local door = move.Door
	if door then
		local open = Smooth((t - opens) / DOOR_TIME) * (1 - Smooth((t - shuts) / DOOR_TIME))
		local swing = move.Chassis.CFrame * door.Hinge * CFrame.Angles(0, door.Side * DOOR_OPEN * open, 0) * door.Hinge:Inverse()
		for _, piece in door.Parts do
			piece.Part.CFrame = swing * piece.At
			piece.Was.LocalTransparencyModifier = 1
		end
	end
end

local function Watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 30) :: Humanoid?
	if not humanoid then return end
	local last: BasePart? = humanoid.SeatPart
	humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
		local seat, left = humanoid.SeatPart, last
		last = seat
		if seat and not left then
			Start(character, humanoid, seat, true)
		elseif left and not seat and left:IsDescendantOf(workspace) then
			Start(character, humanoid, left, false)
		end
	end)
	character.Destroying:Once(function()
		local move = moves[character]
		if move then Stop(move) end
		seen[character] = nil
	end)
end

function GetIn.Start()
	local function Added(player: Player)
		player.CharacterAdded:Connect(Watch)
		if player.Character then Watch(player.Character) end
	end
	Players.PlayerAdded:Connect(Added)
	for _, player in Players:GetPlayers() do task.spawn(Added, player) end

	RunService:BindToRenderStep("GetIn", Enum.RenderPriority.Last.Value + 2, function()
		for _, move in moves do Draw(move) end
		local eye = workspace.CurrentCamera.CFrame.Position
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character.PrimaryPart
			if not character then continue end
			seen[character] = if root and (root.Position - eye).Magnitude < SEEN then Read(character) else nil
		end
	end)
end

return GetIn
