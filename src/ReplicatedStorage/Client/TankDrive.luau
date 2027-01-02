--!strict




local ToySums = require(script.Parent:WaitForChild("ToySums"))

local TankDrive = {}

local TANK = ToySums.TANK
local CLEAR = 2.4
TankDrive.RAMS = 5
TankDrive.LOSES = 0.72



TankDrive.MG = { Every = 0.1, Range = 900, Strays = 0.006, Turn = 6, Up = math.rad(50), Down = math.rad(-12), Behind = 0.6, Sits = Vector3.new(1.9, 2.84, -3.6), Long = 4 }
local MG = TankDrive.MG

export type State = { At: Vector3, Facing: number, Up: Vector3, Speed: number, Falling: number, Yaw: number, Pitch: number, MgYaw: number, MgPitch: number }
function TankDrive.New(at: Vector3, facing: number): State
	return { At = at, Facing = facing, Up = Vector3.yAxis, Speed = 0, Falling = 0, Yaw = 0, Pitch = 0, MgYaw = 0, MgPitch = 0 }
end

local function Share(rate: number, dt: number): number return 1 - math.exp(-rate * dt) end
local function Wrap(angle: number): number return (angle + math.pi) % (2 * math.pi) - math.pi end
TankDrive.Share, TankDrive.Wrap = Share, Wrap



export type World = { Refresh: () -> (), Under: (Vector3, number, number) -> RaycastResult?, Stand: (Vector3, CFrame) -> (number?, Vector3), Blocked: (Vector3, CFrame, number, number) -> boolean }

function TankDrive.World(loose: () -> { Instance }): World
	local ground, solid = RaycastParams.new(), OverlapParams.new()
	ground.FilterType, ground.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
	solid.FilterType, solid.RespectCanCollide, solid.MaxParts = Enum.RaycastFilterType.Exclude, true, 1
	local world = {}
	function world.Refresh()
		local list = loose()
		ground.FilterDescendantsInstances, solid.FilterDescendantsInstances = list, list
	end
	function world.Under(at: Vector3, up: number, down: number): RaycastResult?
		return workspace:Raycast(at + Vector3.new(0, up, 0), Vector3.new(0, -up - down, 0), ground)
	end

	function world.Stand(at: Vector3, facing: CFrame): (number?, Vector3)
		local middle = world.Under(at, 5, 14)
		if not middle then return nil, Vector3.yAxis end
		local x, z = TANK.Wide * 0.42, TANK.Long * 0.4
		local spots = {}
		for i, off in { Vector3.new(-x, 0, -z), Vector3.new(x, 0, -z), Vector3.new(-x, 0, z), Vector3.new(x, 0, z) } do
			local spot = at + facing:VectorToWorldSpace(off)
			local hit = world.Under(spot, 5, 8)
			spots[i] = if hit then hit.Position else Vector3.new(spot.X, middle.Position.Y - 3, spot.Z)
		end
		local ahead = (spots[1] + spots[2] - spots[3] - spots[4]) / 2
		local right = (spots[2] + spots[4] - spots[1] - spots[3]) / 2
		local up = right:Cross(ahead)
		up = if up.Magnitude > 0.01 then up.Unit else Vector3.yAxis
		if up.Y < 0 then up = -up end
		if up.Y < 0.86 then up = Vector3.new(up.X, 1.7 * math.sqrt(up.X * up.X + up.Z * up.Z), up.Z).Unit end
		local high = math.max((spots[1].Y + spots[2].Y + spots[3].Y + spots[4].Y) / 4, middle.Position.Y - 0.5)
		return high, up
	end

	function world.Blocked(at: Vector3, facing: CFrame, ahead: number, deep: number): boolean
		local tall = TANK.Tall - CLEAR
		local box = CFrame.new(at) * facing * CFrame.new(0, CLEAR + tall / 2, -ahead)
		return #workspace:GetPartBoundsInBox(box, Vector3.new(TANK.Wide - 1.4, tall, deep), solid) > 0
	end
	return world
end





function TankDrive.Step(tank: State, world: World, steer: number, throttle: number, dt: number, ram: (front: Vector3) -> string?): number?
	local wants = if throttle >= 0 then throttle * TANK.Top else throttle * TANK.Back
	local pull = TANK.Pull * (if math.abs(wants) < math.abs(tank.Speed) or wants * tank.Speed < 0 then 2.2 else 1) * dt
	local was = tank.Speed
	tank.Speed += math.clamp(wants - tank.Speed, -pull, pull)
	local before = tank.Facing
	local turned = before - steer * TANK.Turn * dt * (if tank.Speed < -1 then -1 else 1)
	local facing = CFrame.Angles(0, turned, 0)
	local way = if tank.Speed >= 0 then 1 else -1
	local ahead = way * TANK.Long / 2
	local stopped: number?, waits = nil, false
	if math.abs(tank.Speed) > 0.2 and world.Blocked(tank.At, facing, ahead + way * 0.5, 2) then
		local answer = if math.abs(tank.Speed) >= TankDrive.RAMS then ram(tank.At + facing.LookVector * (ahead + way * 1.5) + Vector3.new(0, 5, 0)) else nil
		waits = answer == "Wait"
		if answer == "Down" then
			tank.Speed *= TankDrive.LOSES
			world.Refresh()
		end
		if not waits and (answer == nil or world.Blocked(tank.At, facing, ahead + way * 0.5, 2)) then
			stopped, tank.Speed = tank.Speed, 0
		end
		was = tank.Speed
	end

	if steer ~= 0 and world.Blocked(tank.At, facing, 0, TANK.Long - 2) and not world.Blocked(tank.At, CFrame.Angles(0, before, 0), 0, TANK.Long - 2) then
		turned = before
		facing = CFrame.Angles(0, turned, 0)
	end
	tank.Facing = turned


	local along = CFrame.Angles(0, (before + turned) / 2, 0).LookVector
	local to = if waits then tank.At else tank.At + along * (was + tank.Speed) / 2 * dt
	local high, up = world.Stand(to, facing)
	if not high or high <= workspace.FallenPartsDestroyHeight + 60 then
		tank.Speed = 0
		return stopped
	end
	if high < to.Y - 0.3 then
		tank.Falling = math.min(tank.Falling + 110 * dt, 90)
		to = Vector3.new(to.X, math.max(to.Y - tank.Falling * dt, high), to.Z)
	else
		tank.Falling = 0
		to = Vector3.new(to.X, to.Y + (high - to.Y) * Share(12, dt), to.Z)
	end
	tank.At = to
	tank.Up = tank.Up:Lerp(up, Share(7, dt)).Unit
	return stopped
end

function TankDrive.Frame(tank: State): CFrame
	local look = Vector3.new(-math.sin(tank.Facing), 0, -math.cos(tank.Facing))
	look = (look - tank.Up * look:Dot(tank.Up)).Unit
	return CFrame.fromMatrix(tank.At, look:Cross(tank.Up), tank.Up)
end




local function PivotAt(frame: CFrame, yaw: number, mg: boolean): CFrame
	if not mg then return frame * CFrame.new(0, TANK.Ring, 0) end
	local turret = frame * CFrame.new(0, TANK.Ring, MG.Behind) * CFrame.Angles(0, yaw, 0)
	return CFrame.new(turret * MG.Sits) * (frame - frame.Position)
end
TankDrive.Pivot = PivotAt
local function Pivot(tank: State, mg: boolean): CFrame return PivotAt(TankDrive.Frame(tank), tank.Yaw, mg) end

function TankDrive.Muzzle(tank: State, mg: boolean): (Vector3, Vector3, Vector3)
	local pivot = Pivot(tank, mg)
	local gun = pivot * (if mg then CFrame.Angles(0, tank.MgYaw, 0) * CFrame.Angles(tank.MgPitch, 0, 0) else CFrame.Angles(0, tank.Yaw, 0) * CFrame.Angles(tank.Pitch, 0, 0))
	return gun * Vector3.new(0, 0, -(if mg then MG.Long else TANK.Gun)), gun.LookVector, pivot.Position
end


function TankDrive.Turn(tank: State, aim: Vector3, dt: number)
	local shell = ToySums.SHELL
	for _, mg in { false, true } do
		local pivot = Pivot(tank, mg)
		local far = (aim - pivot.Position).Magnitude
		if not (far > 6 and far < 5000) then continue end
		local fly = if mg then 0 else math.min(math.max(far - TANK.Gun, 0) / shell.Speed, shell.Lasts)
		local off = pivot:PointToObjectSpace(aim + Vector3.new(0, shell.Drop * fly * fly / 2, 0))
		local yaw, pitch = math.atan2(-off.X, -off.Z), math.atan2(off.Y, math.sqrt(off.X * off.X + off.Z * off.Z))
		if mg then
			local most = MG.Turn * dt
			tank.MgYaw = Wrap(tank.MgYaw + math.clamp(Wrap(yaw - tank.MgYaw), -most, most))
			tank.MgPitch += math.clamp(math.clamp(pitch, MG.Down, MG.Up) - tank.MgPitch, -most, most)
		else
			local most = TANK.Turret * dt
			tank.Yaw = Wrap(tank.Yaw + math.clamp(Wrap(yaw - tank.Yaw), -most, most))
			tank.Pitch += math.clamp(math.clamp(pitch, TANK.Down, TANK.Up) - tank.Pitch, -most, most)
		end
	end
end



export type Pose = { T: number, At: CFrame, Yaw: number, Pitch: number, MgYaw: number, MgPitch: number, Speed: number }

function TankDrive.Between(list: { Pose }, t: number): Pose?
	local a, b = list[1], list[#list]
	if not a then return nil end
	if t <= a.T then return a end
	if t >= b.T then return b end
	for i = 1, #list - 1 do
		if list[i + 1].T >= t then
			a, b = list[i], list[i + 1]
			break
		end
	end
	local s = (t - a.T) / math.max(b.T - a.T, 1e-4)
	if (b.At.Position - a.At.Position).Magnitude > 40 then return if s < 0.5 then a else b end
	return { T = t, At = a.At:Lerp(b.At, s), Yaw = a.Yaw + Wrap(b.Yaw - a.Yaw) * s, Pitch = a.Pitch + (b.Pitch - a.Pitch) * s,
		MgYaw = a.MgYaw + Wrap(b.MgYaw - a.MgYaw) * s, MgPitch = a.MgPitch + (b.MgPitch - a.MgPitch) * s, Speed = a.Speed + (b.Speed - a.Speed) * s }
end



local KEPT = 1.5
local EASE = 5
local FAR = 25



export type Guess = { Note: (t: number) -> (), Heard: (t: number, at: Vector3, facing: number, speed: number) -> (), Ease: (dt: number) -> (), Owed: Vector3 }
function TankDrive.Guess(tank: State): Guess
	local list: { { T: number, At: Vector3, Facing: number, Speed: number } } = {}
	local moved, turned = Vector3.zero, 0
	local turn, speed = 0, 0
	local guess = { Owed = Vector3.zero }
	function guess.Note(t: number)
		table.insert(list, { T = t, At = tank.At - moved, Facing = tank.Facing - turned, Speed = tank.Speed })
		while #list > 2 and list[2].T < t - KEPT do table.remove(list, 1) end
	end
	function guess.Heard(t: number, at: Vector3, facing: number, goes: number)
		local a, b = nil, nil
		for i = #list, 1, -1 do
			if list[i].T <= t then a, b = list[i], list[i + 1] or list[i] break end
		end
		if not a or not b then return end
		local s = if b.T > a.T then math.clamp((t - a.T) / (b.T - a.T), 0, 1) else 0
		local owed = at - (a.At:Lerp(b.At, s) + moved)
		if not (owed.Magnitude < FAR) then
			tank.At, tank.Facing, tank.Speed, tank.Falling = at, facing, goes, 0
			table.clear(list)
			moved, turned, turn, speed, guess.Owed = Vector3.zero, 0, 0, 0, Vector3.zero
			return
		end
		guess.Owed = if owed.Magnitude > 0.05 then owed else Vector3.zero
		turn = Wrap(facing - (a.Facing + (b.Facing - a.Facing) * s + turned))
		speed = goes - (a.Speed + (b.Speed - a.Speed) * s)
		if math.abs(speed) < 2 then speed = 0 end
	end
	function guess.Ease(dt: number)
		local s = Share(EASE, dt)
		local step = guess.Owed * s
		tank.At += step
		moved += step
		guess.Owed -= step
		tank.Facing += turn * s
		turned += turn * s
		turn -= turn * s
		tank.Speed += speed * s
		speed -= speed * s
	end
	return guess
end

return TankDrive
