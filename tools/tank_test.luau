


local fs = require("./gamefiles")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local function Check(what, ok) if not ok then error(what, 2) end end
local function Read(path) return (string.gsub(fs.readFile(path), "\r\n", "\n")) end


local walls, Kerb = {}, function(_) return 0 end
local world = {
	FallenPartsDestroyHeight = -500,
	Raycast = function(_, from, way)
		local floor = Kerb(from)
		return if way.Y < 0 and from.Y >= floor and from.Y + way.Y <= floor then { Position = Vector3.new(from.X, floor, from.Z), Normal = Vector3.yAxis } else nil
	end,
	GetPartBoundsInBox = function(_, at, size)
		local found = {}
		for _, wall in walls do
			for i = 0, 80 do
				local spot = at * (size * Vector3.new(i % 9 / 8 - 0.5, 0, i // 9 / 8 - 0.5))
				local off = (spot - wall.At):Abs() - wall.Size / 2
				if off.X < 0 and off.Y < 0 and off.Z < 0 then table.insert(found, wall) break end
			end
		end
		return found
	end,
}
local Sums = luau.load(Read("src/ReplicatedStorage/Client/ToySums.luau"), { environment = { Vector3 = Vector3 } })()
local Drive = luau.load(Read("src/ReplicatedStorage/Client/TankDrive.luau"), { debugName = "TankDrive", environment = {
	require = function() return Sums end, script = { Parent = { WaitForChild = function() end } }, workspace = world, Vector3 = Vector3, CFrame = CFrame, Enum = roblox.Enum,
	RaycastParams = { new = function() return {} end }, OverlapParams = { new = function() return {} end },
} })()
local TANK, MG = Sums.TANK, Drive.MG
local ways = Drive.World(function() return {} end)
local function Stops() return nil end
local function Go(tank, steer, throttle, seconds, fps, ram)
	for _ = 1, math.floor(seconds * fps + 0.5) do Drive.Step(tank, ways, steer, throttle, 1 / fps, ram or Stops) end
end


do
	local ends = {}
	for _, fps in { 20, 60, 144 } do
		local tank = Drive.New(Vector3.zero, 0)
		Go(tank, 0, 1, 3, fps) Go(tank, 1, 1, 2, fps) Go(tank, -0.5, 0.6, 2, fps) Go(tank, 0, 0, 1, fps)
		table.insert(ends, tank)
	end
	for _, tank in ends do
		Check("small steps and big ones end in the same place", (tank.At - ends[1].At).Magnitude < 1.5 and math.abs(Drive.Wrap(tank.Facing - ends[1].Facing)) < 0.01)
	end
	Check("it went somewhere, no faster than it goes", ends[1].At.Magnitude > 60 and ends[1].Speed <= TANK.Top)
	local back = Drive.New(Vector3.zero, 0)
	Go(back, 0, -1, 4, 60)
	Check("backwards is the other way", back.At.Z > 10 and math.abs(back.Speed + TANK.Back) < 0.01)
end


do
	Kerb = function(at) return if at.Z < -40 then 1 else 0 end
	local tank = Drive.New(Vector3.zero, 0)
	local last, most = 0, 0
	for _ = 1, 60 * 5 do
		Go(tank, 0, 1, 1 / 60, 60)
		most, last = math.max(most, math.abs(tank.At.Y - last)), tank.At.Y
		local frame = Drive.Frame(tank)
		Check("always square to itself", math.abs(frame.UpVector.Magnitude - 1) < 1e-3 and frame.LookVector.Z < -0.8)
	end
	Check("it climbs a kerb", math.abs(tank.At.Y - 1) < 0.05)
	Check("without a jump in it", most < 0.2)
	Kerb = function() return 0 end

	table.insert(walls, { At = Vector3.new(0, 5, -60), Size = Vector3.new(60, 12, 2) })
	tank = Drive.New(Vector3.zero, 0)
	Go(tank, 0, 1, 5, 60)
	Check("a wall that stays up stops it", tank.At.Z - TANK.Long / 2 > -61 and tank.At.Z < -30 and tank.Speed < Drive.RAMS)

	tank = Drive.New(Vector3.zero, 0)
	Go(tank, 0, 1, 5, 60, function() return "Wait" end)
	Check("one that may come down holds it", tank.At.Z - TANK.Long / 2 > -61 and tank.Speed > TANK.Top * 0.9)
	table.clear(walls)
	Go(tank, 0, 1, 1, 60)
	Check("and lets it on at the same speed", tank.At.Z < -60)

	table.insert(walls, { At = Vector3.new(0, 5, -60), Size = Vector3.new(60, 12, 2) })
	tank = Drive.New(Vector3.zero, 0)
	local rams = 0
	Go(tank, 0, 1, 6, 60, function() rams += 1 table.clear(walls) return "Down" end)
	Check("one that comes down only slows it", rams == 1 and tank.At.Z < -70)

	table.insert(walls, { At = Vector3.new(-9, 5, 0), Size = Vector3.new(2, 12, 60) })
	tank = Drive.New(Vector3.zero, 0)
	Go(tank, -1, 0, 3, 60)
	Check("its corner doesn't swing through one", math.abs(tank.Facing) < 0.35)
	table.clear(walls)
end



local function Play(ping, shove, blind)
	local mine, theirs = Drive.New(Vector3.zero, 0), Drive.New(Vector3.zero, 0)
	local guess = Drive.Guess(mine)
	local up, down, now = {}, {}, 0
	local steer, throttle, lag = 0, 0, nil
	local wants, saidAt = nil, -1
	local jump, wrong = 0, 0
	local rough = {}
	for frame = 1, 60 * 12 do
		now = frame / 60
		local s = if now % 4 < 2 then 0 elseif now % 4 < 3 then 1 else -0.7
		local t = if now < 9 then 1 else 0
		if s ~= wants and now - saidAt > 0.13 or now - saidAt > 0.4 then
			wants, saidAt = s, now
			table.insert(up, { At = now + ping / 2 + math.random() * ping * 0.3, S = s, T = t, Said = now })
		end
		if frame % 3 == 0 then
			for i = #up, 1, -1 do
				if up[i].At <= now then
					local one = table.remove(up, i)
					steer, throttle = one.S, one.T
					local new = now - one.Said
					lag = if lag then lag + (new - lag) * 0.15 else new
				end
			end
			Drive.Step(theirs, ways, steer, throttle, 1 / 20, Stops)
			if shove and frame == 60 * 5 then theirs.At += shove end
			if lag and not blind then table.insert(down, { At = now + ping / 2 + math.random() * ping * 0.3, T = now - lag, P = theirs.At, F = theirs.Facing, V = theirs.Speed }) end
		end
		for i = #down, 1, -1 do
			if down[i].At <= now then
				local one = table.remove(down, i)
				guess.Heard(one.T, one.P, one.F, one.V)
			end
		end
		local before = mine.At
		Drive.Step(mine, ways, s, t, 1 / 60, Stops)
		guess.Note(now)
		guess.Ease(1 / 60)
		local moved = (mine.At - before).Magnitude
		jump = math.max(jump, moved)
		table.insert(rough, moved)
	end
	local shake = 0
	for i = 2, #rough do shake = math.max(shake, math.abs(rough[i] - rough[i - 1])) end
	wrong = (mine.At - theirs.At).Magnitude
	return wrong, jump, shake
end
math.randomseed(7)
for _, ping in { 0.03, 0.12, 0.3 } do
	local wrong, jump, shake = Play(ping)
	Check(`both end in the same place at {ping * 1000} ms: {wrong}`, wrong < 0.6)
	Check(`and it never jumps on the way at {ping * 1000} ms: {jump}, {shake}`, jump < TANK.Top / 60 * 1.6 and shake < 0.16)
end
do
	local wrong, jump = Play(0.12, Vector3.new(6, 0, 0))
	Check("something only the server saw is let in, a little at a time", wrong < 0.8 and jump < 1.4)
	wrong = Play(0.12, Vector3.new(80, 0, 0))
	Check("put somewhere else altogether: straight there", wrong < 1)
	wrong = Play(0.12, Vector3.new(6, 0, 0), true)
	Check("(and this test sees it when it isn't)", wrong > 4)

	local tank = Drive.New(Vector3.zero, 0)
	local guess = Drive.Guess(tank)
	guess.Heard(5, Vector3.new(3, 0, 0), 0, 0)
	guess.Ease(1)
	Check("nothing to hold it against, nothing done", tank.At == Vector3.zero)
end


do
	local list = {}
	for i = 0, 10 do table.insert(list, { T = i / 20, At = CFrame.new(0, 0, -i) * CFrame.Angles(0, i * 0.02, 0), Yaw = Drive.Wrap(3 + i * 0.05), Pitch = 0, MgYaw = 0, MgPitch = 0, Speed = 20 }) end
	local last
	for frame = 0, 60 do
		local pose = Drive.Between(list, frame / 120)
		if last then
			Check("it moves the same amount every frame", math.abs((pose.At.Position - last.At.Position).Magnitude - 20 / 120) < 0.01)
			Check("and the gun goes the short way round", math.abs(Drive.Wrap(pose.Yaw - last.Yaw)) < 0.01)
		end
		last = pose
	end
	Check("late or early it stands at the last or the first", Drive.Between(list, 99) == list[11] and Drive.Between(list, -1) == list[1] and Drive.Between({}, 0) == nil)
	list[11] = table.clone(list[11])
	list[11].At = CFrame.new(500, 0, 0)
	Check("nobody sees it fly across the city", Drive.Between(list, 0.49).At.Position.X == 500)
end


for _, facing in { 0, 2.2, -1 } do
	for _, off in { Vector3.new(0, 4, -120), Vector3.new(90, 20, 60), Vector3.new(-200, 2, 10) } do
		local tank = Drive.New(Vector3.new(50, 0, 80), facing)
		tank.Up = Vector3.new(0.1, 1, 0.05).Unit
		local aim = tank.At + off
		for _ = 1, 60 * 6 do Drive.Turn(tank, aim, 1 / 60) end
		local from, way, pivot = Drive.Muzzle(tank, true)
		local closest = from + way * (aim - from):Dot(way)
		Check("the machine gun points at it", (closest - aim).Magnitude < 0.5 and math.abs((from - pivot).Magnitude - MG.Long) < 0.01)
		Check("from on top of the turret", pivot.Y - tank.At.Y > TANK.Tall)
		local at, best = nil, math.huge
		from, way = Drive.Muzzle(tank, false)
		for i = 0, 400 do
			at = Sums.Where(Sums.SHELL, from, way, i / 200)
			best = math.min(best, (at - aim).Magnitude)
		end
		Check(`and a shell comes down on it: {best}`, best < 3)
	end
end
do
	local tank = Drive.New(Vector3.zero, 0)
	Drive.Turn(tank, Vector3.new(0, 5, 500), 0.25)
	Check("neither turns faster than it can", math.abs(tank.Yaw) <= TANK.Turret * 0.25 + 1e-6 and math.abs(tank.MgYaw) <= MG.Turn * 0.25 + 1e-6 and math.abs(tank.MgYaw) > math.abs(tank.Yaw))
	for _, at in { Vector3.new(0 / 0, 0, 0), Vector3.new(math.huge, 0, 0), Vector3.zero } do Drive.Turn(tank, at, 0.1) end
	Check("nor at nothing", tank.Yaw == tank.Yaw and tank.MgYaw == tank.MgYaw and tank.MgPitch == tank.MgPitch and tank.Pitch == tank.Pitch)
	for _ = 1, 100 do Drive.Turn(tank, Vector3.new(0, 900, -20), 0.1) end
	Check("up only as far as they go", math.abs(tank.Pitch - TANK.Up) < 1e-6 and math.abs(tank.MgPitch - MG.Up) < 1e-6)
end

print("tank: ok")
