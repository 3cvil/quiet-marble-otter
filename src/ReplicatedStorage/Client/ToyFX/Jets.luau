--!strict



local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Base = require(script.Parent:WaitForChild("Base"))
local Radio = require(script.Parent:WaitForChild("Radio"))
local StrikeSums = require(script.Parent.Parent:WaitForChild("StrikeSums"))
local Words = require(script.Parent:WaitForChild("Words"))
local Blast, BlastSums, Kit = Base.Blast, Base.BlastSums, Base.Kit

local Jets = {}
local V, rgb = Vector3.new, Color3.fromRGB
local RED = rgb(224, 62, 48)
local HEARS = 1500
local FLYBY, LOUDEST = 84409624659763, 3
local BOOM = 9113077473

local TIP, TAIL = V(15.8, 0, 9.5), 19

type Going = { Over: boolean }
local current: Going? = nil


local function Mark(spot: Vector3, seconds: number, mine: Going)
	local point = Base.Point(spot + V(0, 0.4, 0))
	local low = Base.Low()
	Blast.Puffs("Mark", { Rate = if low then 9 else 22, Color = ColorSequence.new(rgb(206, 44, 34), rgb(150, 48, 42)), Size = Kit.Fades(0, 0.8, 0.3, 4, 1, 13), Transparency = Kit.Fades(0, 0.35, 0.3, 0.3, 1, 1),
		Lifetime = NumberRange.new(3, 5), Speed = NumberRange.new(5, 9), SpreadAngle = Vector2.new(10, 10), Drag = 0.3, Acceleration = V(2.2, 1, 1), Enabled = true }).Parent = point
	local light = Base.Light(point, RED, 22, 2.5)
	Base.Say(9114429835, point, { Loud = 0.7, Heard = 140, Near = 10, Speed = 1.8, Lasts = seconds - 1 })
	Base.Every(function(t)
		if t < seconds and not mine.Over then return false end
		light.Enabled = false
		Base.Stop(point, 5)
		return true
	end)
end

local function Bomb(fall: StrikeSums.Fall, began: number, mine: Going)
	local mesh: Model? = nil
	Base.Every(function()
		local t = Base.Now() - began
		if t >= fall.Lands or mine.Over then
			if mesh then mesh:Destroy() end
			return true
		end
		if t < fall.Drops then return false end
		mesh = mesh or Base.Piece("Bomb")
		if not mesh then return true end
		local at = StrikeSums.Bomb(fall, t)
		local on = StrikeSums.Bomb(fall, t + 0.03) - StrikeSums.Bomb(fall, t - 0.03)
		mesh:PivotTo(CFrame.lookAlong(at, if on.Magnitude > 0.01 then on else fall.Way))
		return false
	end)
end

local function Jet(run: StrikeSums.Run, n: number, began: number, mine: Going)
	local low = Base.Low()
	local jet: Model? = nil
	local point = Base.Point(run.Spot)
	local burn = Blast.Flames("Burner", 4.5)
	burn.Lifetime, burn.Speed, burn.Rate, burn.SpreadAngle, burn.LockedToPart = NumberRange.new(0.05, 0.1), NumberRange.new(4, 20), if low then 30 else 60, Vector2.new(4, 4), true
	burn.Parent = point

	local tips = {}
	for side = -1, 1, 2 do
		local a, b = Base.Point(run.Spot), Base.Point(run.Spot)
		local trail = Kit.Make("Trail", { Attachment0 = a, Attachment1 = b, Lifetime = if low then 0.9 else 1.8, LightInfluence = 0.4, Transparency = Kit.Fades(0, 0.45, 1, 1), Color = ColorSequence.new(rgb(236, 240, 244)),
			WidthScale = Kit.Fades(0, 1, 1, 2.6), FaceCamera = true, Enabled = false }, a)
		table.insert(tips, { Side = side, A = a, B = b, Trail = trail })
	end
	local shown = 0
	Base.Every(function()
		local t = Base.Now() - began
		if t > run.Ends or mine.Over then
			if jet then jet:Destroy() end
			Base.Stop(point, 1)
			for _, tip in tips do
				Base.Stop(tip.A, 3)
				Base.Stop(tip.B, 3)
			end
			return true
		end
		local dish, lit = StrikeSums.Jet(run, n, t)
		if not dish then
			shown = 0
			burn.Enabled = false
			for _, tip in tips do tip.Trail.Enabled = false end
			if jet then
				jet:Destroy()
				jet = nil
			end
			return false
		end
		local stands = CFrame.lookAlong(dish.At, dish.Look, dish.Up)
		if not jet then
			local pieces = ReplicatedStorage:FindFirstChild("ToyPieces")
			jet = Base.Piece(if pieces and pieces:FindFirstChild("Fighter") then "Fighter" else "Jet")
		end
		if jet then jet:PivotTo(stands) end
		point.CFrame = CFrame.lookAlong(dish.At - dish.Look * TAIL, -dish.Look) * CFrame.Angles(-math.pi / 2, 0, 0)
		for _, tip in tips do
			local at = stands * V(TIP.X * tip.Side, TIP.Y, TIP.Z)
			tip.A.Position, tip.B.Position = at, at + dish.Up * 0.4
		end
		shown += 1
		if shown == 2 then
			for _, tip in tips do
				tip.Trail:Clear()
				tip.Trail.Enabled = true
			end
		end
		burn.Enabled = lit
		return false
	end)
end


local function Noise(run: StrikeSums.Run, n: number, about: number, began: number, loud: number, speed: number, boom: boolean, mine: Going)
	Base.Every(function()
		local t = Base.Now() - began
		if mine.Over or t > about + 3 then return true end
		if t < about - LOUDEST / speed - 1.6 then return false end
		local eye = Base.Eye()
		local when, far = about, math.huge
		for i = -8, 8 do
			local dish = StrikeSums.Jet(run, n, about + i * 0.2)
			local off = if dish then (dish.At - eye).Magnitude else math.huge
			if off < far then when, far = about + i * 0.2, off end
		end
		if far == math.huge then return true end
		local peak = when + BlastSums.Delay(far)
		local early = peak - LOUDEST / speed - t
		Base.After(math.max(early, 0), function()
			if mine.Over then return end
			Base.Say(FLYBY, nil, { Loud = loud * math.clamp(1.15 - far / 2200, 0.12, 1), Speed = speed, Skip = math.max(-early, 0) * speed, Lasts = 7 / speed })
		end)
		if boom then
			Base.After(math.max(peak - t, 0), function()
				if mine.Over then return end
				local near = math.clamp(1.1 - far / 1600, 0.15, 1)
				Base.Say(BOOM, nil, { Loud = 1.6 * near, Speed = 1.5, Lasts = 2.5 })
				Blast.Shake(2.2 * near)
			end)
		end
		return true
	end)
end



local ROAR, WHINE = 75130957161939, 73745610993816
local CARRIES = 2900
local function Roar(run: StrikeSums.Run, began: number, mine: Going)
	local roar = Base.Say(ROAR, nil, { Loud = 0.01, Speed = 0.7, Loop = true })
	local whine = Base.Say(WHINE, nil, { Loud = 0.01, Speed = 1, Loop = true })
	local looks, loud, pitch, each = 0, 0, 1, if Base.Low() then 3 else 2
	Base.Every(function(age, dt)
		local t = Base.Now() - began
		if mine.Over or t > run.Ends + 2 then
			Base.Hush(roar, 1)
			Base.Hush(whine, 1)
			return true
		end
		if age >= looks then
			looks = age + 0.1
			local eye, best = Base.Eye(), 0
			for n = 1, run.Jets, each do
				local now = StrikeSums.Jet(run, n, t)
				local dish = StrikeSums.Jet(run, n, t - (if now then BlastSums.Delay((now.At - eye).Magnitude) else 0))
				if not dish then continue end
				local off = eye - dish.At
				local share = math.clamp(1 - off.Magnitude / CARRIES, 0, 1) ^ 2
				if share <= best then continue end
				best = share
				local coming = StrikeSums.SPEED * (if off.Magnitude > 1 then dish.Look:Dot(off.Unit) else 0)
				pitch = math.clamp(BlastSums.SOUND / (BlastSums.SOUND - coming), 0.72, 1.6)
			end
			loud = best * (0.75 + 0.05 * run.Jets) * math.clamp(pitch, 0.75, 1.35)
		end
		local ease = math.min(dt * 5, 1)
		roar.Volume += (loud * 1.7 - roar.Volume) * ease
		whine.Volume += (loud * 0.6 * math.max(pitch - 0.8, 0.1) - whine.Volume) * ease
		roar.PlaybackSpeed += (0.72 * pitch - roar.PlaybackSpeed) * ease
		whine.PlaybackSpeed += (1.15 * pitch - whine.PlaybackSpeed) * ease
		return false
	end)
end

function Jets.Call(spot: Vector3, way: Vector3, began: number, jets: number, each: number, tops: { number }, by: Player?)
	Jets.Off()
	local mine: Going = { Over = false }
	current = mine
	local run = StrikeSums.Run(spot, way, jets, each, tops)
	local low, called = Base.Low(), by == game:GetService("Players").LocalPlayer
	Mark(spot, math.max(run.First - (Base.Now() - began), 1), mine)
	if called or Base.Far(spot) < HEARS then
		Radio.Talk(StrikeSums.StrikeTalk(run), began)
		if not called then
			Words.Say("AIRSTRIKE", RED)
			Base.After(3, Words.Off)
		end
	end
	Roar(run, began, mine)
	for n = 1, jets do Jet(run, n, began, mine) end

	Noise(run, 1, StrikeSums.OVER, began, 1.5, 0.92, false, mine)
	for n = 1, jets, if low then 2 else 1 do
		Noise(run, n, run.Pulls[n], began, 1.5 / math.sqrt(math.min(jets, 4)), 1 + (n * 37 % 10) * 0.012, false, mine)
	end
	Noise(run, 1, run.Again, began, 1.3, 1.25, true, mine)
	for i, fall in run.Falls do
		if not low or i % 2 == 1 then Bomb(fall, began, mine) end
	end

	Base.After(math.max(run.First - 2.2 - (Base.Now() - began), 0), function()
		if not mine.Over then Base.Say(116150406781332, spot, { Loud = 1.4, Heard = 700, Near = 60, Speed = 1.7, Lasts = 2.1 }) end
	end)
end

function Jets.Off()
	if current then current.Over = true end
	current = nil
end
function Jets.Stop()
	if not current then return end
	Jets.Off()
	Radio.Stop()
	Words.Off()
end

return Jets
