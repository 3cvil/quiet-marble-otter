--!strict



local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local MOST = 70
local GRAVITY = Vector3.new(0, -110, 0)
local LIES, FADES = 5, 0.8
local FLIES = 4
local STILL = 9

type Shard = { Part: BasePart, At: Vector3, Speed: Vector3, Turn: CFrame, Spin: Vector3, Clear: number, Until: number, Down: boolean }
local shards: { Shard } = {}
local link: RBXScriptConnection? = nil
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true

local Shards = {}

local function Ignored(cars: Instance): { Instance }
	local list: { Instance } = { cars }
	for _, player in Players:GetPlayers() do
		if player.Character then table.insert(list, player.Character) end
	end
	return list
end

local function Step(dt: number)
	local now = os.clock()
	for i = #shards, 1, -1 do
		local s = shards[i]
		if now > s.Until or not s.Part.Parent then
			s.Part:Destroy()
			table.remove(shards, i)
			continue
		end
		if s.Down then
			local left = s.Until - now
			if left < FADES then s.Part.Transparency = s.Clear + (1 - s.Clear) * (1 - left / FADES) end
			continue
		end
		s.Speed += GRAVITY * dt
		local step = s.Speed * dt
		local hit = workspace:Raycast(s.At, step, params)
		if hit then
			s.At = hit.Position + hit.Normal * 0.04
			local into = s.Speed:Dot(hit.Normal)
			if hit.Normal.Y > 0.7 and -into < STILL then
				s.Down, s.Until = true, now + LIES + math.random()
				s.Part.CFrame = CFrame.fromMatrix(s.At, hit.Normal, hit.Normal:Cross(s.Turn.ZVector + Vector3.new(0.01, 0, 0.01)).Unit)
				continue
			end
			s.Speed = (s.Speed - hit.Normal * into) * 0.55 - hit.Normal * into * 0.3
			s.Spin *= 0.6
		else
			s.At += step
		end
		s.Turn = CFrame.fromEulerAnglesXYZ(s.Spin.X * dt, s.Spin.Y * dt, s.Spin.Z * dt) * s.Turn
		s.Part.CFrame = s.Turn + s.At
	end
	if #shards == 0 and link then
		link:Disconnect()
		link = nil
	end
end

local function Some(from: number, to: number): number return from + math.random() * (to - from) end


function Shards.Throw(at: Vector3, way: Vector3, force: number, count: number, looks: { { any } }, cars: Instance, big: number?)
	params.FilterDescendantsInstances = Ignored(cars)
	for i = 1, math.min(count, MOST - #shards) do
		local look = looks[(i - 1) % #looks + 1]
		local part = Instance.new("WedgePart")
		part.Size = Vector3.new(0.05, Some(0.08, 0.26), Some(0.14, 0.42)) * (big or 1)
		part.Color, part.Material, part.Transparency = look[1], look[2], look[3]
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
		local turn = CFrame.fromEulerAnglesXYZ(Some(0, 6), Some(0, 6), Some(0, 6))
		local from = at + Vector3.new(Some(-1, 1), Some(0, 1), Some(-1, 1))
		part.CFrame = turn + from
		part.Parent = workspace
		table.insert(shards, { Part = part, At = from, Turn = turn, Clear = look[3], Until = os.clock() + FLIES, Down = false,
			Speed = (way * Some(-20, -4) + Vector3.new(Some(-14, 14), Some(4, 20), Some(-14, 14))) * force,
			Spin = Vector3.new(Some(-20, 20), Some(-20, 20), Some(-20, 20)) })
	end
	if not link and #shards > 0 then link = RunService.Heartbeat:Connect(Step) end
end


local RUBBER = { { Color3.fromRGB(24, 24, 25), Enum.Material.Rubber, 0 }, { Color3.fromRGB(38, 37, 36), Enum.Material.Rubber, 0 } }
function Shards.Rubber(at: Vector3, out: Vector3, force: number, count: number, cars: Instance, big: number?)
	Shards.Throw(at, -out, force, count, RUBBER, cars, big)
end

return Shards
