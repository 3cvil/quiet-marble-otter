--!strict



local Debris = game:GetService("Debris")
local Players = game:GetService("Players")

local Base = require(script.Parent:WaitForChild("Base"))
local GearSums = require(script.Parent.Parent:WaitForChild("GearSums"))
local Blast, Kit = Base.Blast, Base.Kit

local Gear = {}
local V, rgb, Fades = Vector3.new, Color3.fromRGB, Kit.Fades
local WHITE = Color3.new(1, 1, 1)
local FAR = 500
local player = Players.LocalPlayer


local STAR, BUBBLE = "rbxasset://textures/particles/sparkles_main.dds", "rbxassetid://10629486529"
local SPLATS = { "rbxassetid://105086325968837", "rbxassetid://82409095742864", "rbxassetid://112884837412281" }
local SPRING, BASS, PAINT, CLICK = "rbxasset://sounds/short spring sound.wav", "rbxasset://sounds/bass.wav", "rbxasset://sounds/paintball.wav", "rbxasset://sounds/electronicpingshort.wav"
Gear.PAINTS = { rgb(255, 59, 59), rgb(255, 149, 0), rgb(255, 221, 0), rgb(64, 214, 74), rgb(0, 200, 230), rgb(40, 98, 255), rgb(178, 62, 255), rgb(255, 80, 180) }

local function Near(at: Vector3, far: number?): boolean return Base.Far(at) < (far or FAR) end
local function Pick(list: { any }): any return list[math.random(#list)] end
local function Chest(character: Model?): BasePart?
	local torso = character and character:FindFirstChild("Torso")
	return if torso and torso:IsA("BasePart") then torso else nil
end
local function Muzzle(character: Model?): Attachment?
	local tool = character and character:FindFirstChildOfClass("Tool")
	local tip = tool and tool:FindFirstChild("Muzzle", true)
	return if tip and tip:IsA("Attachment") then tip else nil
end


local function Puff(at: Vector3, colour: Color3, count: number, size: number, speed: number)
	local point = Base.Point(at)
	Base.Smoke("Puff", point, { Color = ColorSequence.new(colour), Size = Fades(0, size * 0.4, 0.3, size, 1, size * 1.5), Transparency = Fades(0, 0.15, 0.5, 0.45, 1, 1), Lifetime = NumberRange.new(0.4, 0.9),
		Speed = NumberRange.new(speed * 0.5, speed), SpreadAngle = Vector2.new(180, 180), Drag = 4 }):Emit(if Base.Low() then math.ceil(count / 2) else count)
	Base.Stop(point, 1.2)
end
local function Stars(at: Vector3, colour: Color3, count: number, speed: number)
	local point = Base.Point(at)
	Kit.Emitter("Stars", point, 0, false, { Texture = STAR, LightEmission = 0.7, Brightness = 2.5, Color = ColorSequence.new(colour), Size = Fades(0, 1.1, 0.7, 0.8, 1, 0), Lifetime = NumberRange.new(0.4, 0.8),
		Speed = NumberRange.new(speed * 0.6, speed), SpreadAngle = Vector2.new(180, 180), Drag = 3, Acceleration = V(0, -14, 0), RotSpeed = NumberRange.new(-200, 200) }):Emit(if Base.Low() then math.ceil(count / 2) else count)
	Base.Stop(point, 1)
end
local function Glint(at: Vector3, colour: Color3, size: number)
	local point = Base.Point(at)
	Kit.Emitter("Glint", point, 0, false, { Texture = Kit.SOFT, LightEmission = 1, Brightness = 3, Color = ColorSequence.new(colour), Size = Fades(0, size * 0.5, 0.4, size, 1, size * 1.1), Transparency = Fades(0, 0.1, 1, 1),
		Lifetime = NumberRange.new(0.16), Speed = NumberRange.new(0) }):Emit(1)
	Base.Stop(point, 0.5)
end


local swinging: { [Motor6D]: boolean } = {}
local function Arm(character: Model?, seconds: number, turn: (t: number) -> number)
	local torso = Chest(character)
	local shoulder = torso and torso:FindFirstChild("Right Shoulder")
	if not (torso and shoulder and shoulder:IsA("Motor6D")) or swinging[shoulder] or not Near(torso.Position) then return end
	swinging[shoulder] = true
	local rest = shoulder.C0
	Base.Every(function(t)
		if t >= seconds or not shoulder.Parent then
			swinging[shoulder] = nil
			if shoulder.Parent then shoulder.C0 = rest end
			return true
		end
		shoulder.C0 = CFrame.new(rest.Position) * CFrame.Angles(turn(t), 0, 0) * rest.Rotation
		return false
	end)
end
local function Between(t: number, from: number, to: number): number return math.clamp((t - from) / (to - from), 0, 1) end

local function Chop(up: number, wind: number, hit: number, down: number, stays: number, back: number): (t: number) -> number
	return function(t)
		if t < wind then return up * Between(t, 0, wind) end
		if t < hit then return up + (down - up) * Between(t, wind, hit) end
		return down * (1 - Between(t, stays, back) ^ 2)
	end
end



function Gear.Cut(character: Model?, cut: string)
	local torso = Chest(character)
	if not (character and torso) or not Near(torso.Position) then return end
	local tool = character:FindFirstChildOfClass("Tool")
	local blade = tool and tool:FindFirstChild("Blade", true)
	if blade and blade:IsA("BasePart") then
		local top, foot = Instance.new("Attachment"), Instance.new("Attachment")
		top.Position, foot.Position = V(0, 0, blade.Size.Z * 0.48), V(0, 0, -blade.Size.Z * 0.1)
		top.Parent, foot.Parent = blade, blade
		local trail = Kit.Make("Trail", { Attachment0 = top, Attachment1 = foot, Lifetime = if cut == "Lunge" then 0.3 else 0.18, LightEmission = 0.6, LightInfluence = 0, Transparency = Fades(0, 0.35, 1, 1), Color = ColorSequence.new(rgb(225, 238, 255)) }, blade)
		Base.After(if cut == "Lunge" then 0.7 else 0.35, function()
			trail.Enabled = false
			for _, thing in { trail, top, foot } do Debris:AddItem(thing, 0.4) end
		end)
	end
	Base.Say(if cut == "Lunge" then 12222208 else 12222216, torso, { Loud = 0.8, Heard = 140, Near = 12, Lasts = 1.2 })
	if cut == "Lunge" then Arm(character, 0.75, function(t) return if t < 0.1 then 0.5 * t / 0.1 elseif t < 0.18 then 0.5 * (1 - Between(t, 0.1, 0.18)) else 0 end)
	else Arm(character, 0.38, Chop(1.5, 0.07, 0.15, -0.75, 0.18, 0.38)) end
end

local flashing = 0
local function Lit(body: Model, colour: Color3)
	if flashing >= 8 then return end
	flashing += 1
	local light = Kit.Make("Highlight", { Adornee = body, FillColor = colour, OutlineColor = colour, FillTransparency = 0.1, OutlineTransparency = 0.3, DepthMode = Enum.HighlightDepthMode.Occluded }, Base.Holder())
	Base.Every(function(t)
		light.FillTransparency, light.OutlineTransparency = 0.1 + t * 4, 0.3 + t * 3.2
		if t < 0.22 then return false end
		light:Destroy()
		flashing -= 1
		return true
	end)
end
function Gear.Zing(at: Vector3, how: string)
	if not Near(at) then return end
	for _, one in Players:GetPlayers() do
		local torso = Chest(one.Character)
		if torso and (torso.Position - at).Magnitude < 4 then Lit(one.Character :: Model, WHITE) end
	end
	Glint(at, WHITE, if how == "Slash" then 2.5 else 3.5)
	Stars(at, rgb(255, 236, 140), if how == "Slash" then 8 else 14, 30)
	if how == "Ball" then Base.Say(SPRING, at, { Loud = 1, Heard = 200, Near = 16, Speed = 0.8, Lasts = 1.5 })
	else Base.Say(9113508185, at, { Loud = 1, Heard = 200, Near = 14, Speed = if how == "Lunge" then 1.1 else 1.5, Lasts = 0.6 }) end
end




function Gear.Blow(character: Model?, way: Vector3)
	local torso = Chest(character)
	if not torso or not Near(torso.Position, 350) then return end
	local tip = Muzzle(character)
	local from = if tip then tip.WorldPosition else torso.Position + V(0, 1, 0) + way * 2
	local point = Base.Point(from)
	point.CFrame = CFrame.lookAlong(from, way) * CFrame.Angles(-math.pi / 2, 0, 0)
	local bubbles = Kit.Emitter("Bubbles", point, if Base.Low() then 16 else 44, false, { Texture = BUBBLE, LightEmission = 0.25, Brightness = 1.4, LightInfluence = 0.4,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.12, 0.75, 0.45), NumberSequenceKeypoint.new(0.5, 1, 0.6), NumberSequenceKeypoint.new(0.97, 1.15, 0.7), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = Fades(0, 0.2, 0.9, 0.3, 1, 0.8), Lifetime = NumberRange.new(1, 2.4), Speed = NumberRange.new(14, 34), SpreadAngle = Vector2.new(11, 11), Drag = 1.4, Acceleration = V(0, 2.6, 0),
		Rotation = NumberRange.new(-25, 25), RotSpeed = NumberRange.new(-40, 40) })
	bubbles.Squash = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, 0.16), NumberSequenceKeypoint.new(0.5, -0.16), NumberSequenceKeypoint.new(0.75, 0.14), NumberSequenceKeypoint.new(1, 0) })
	bubbles.Enabled = true
	Base.After(0.42, function() Base.Stop(point, 2.6) end)
	Base.Say(11895499, torso, { Loud = 0.35, Heard = 90, Near = 10, Speed = 1.5 + math.random() * 0.3, Lasts = 0.5 })
end
function Gear.Pop(at: Vector3)
	if not Near(at) then return end
	local point = Base.Point(at)
	Kit.Emitter("Drops", point, 0, false, { Texture = BUBBLE, LightEmission = 0.3, Size = Fades(0, 0.5, 1, 0.1), Transparency = Fades(0, 0.1, 1, 0.7), Lifetime = NumberRange.new(0.35, 0.8), Shape = Enum.ParticleEmitterShape.Sphere,
		Speed = NumberRange.new(14, 26), SpreadAngle = Vector2.new(180, 180), Drag = 3, Acceleration = V(0, -30, 0) }):Emit(if Base.Low() then 10 else 26)
	Base.Stop(point, 1)
	Glint(at, rgb(225, 245, 255), 4)
	Base.Say(11895500, at, { Loud = 1.2, Heard = 220, Near = 16, Lasts = 1 })
end



type Flying = { Kind: string, Sums: GearSums.Ball, Piece: PVInstance?, Body: BasePart?, From: Vector3, Velocity: Vector3, Since: number, Last: Vector3, Ends: number, Spin: CFrame, Tick: number, Spark: ParticleEmitter?, Gone: boolean }
local flying: { [number]: Flying } = {}
local count = 0
local solid = RaycastParams.new()
solid.RespectCanCollide, solid.CollisionGroup = true, "BulletCasings"
local PIECES = { Bomb = "RoundBomb", Banana = "Banana", Superball = "Superball", Slingshot = "Pellet" }

local function Drop(ball: Flying)
	if ball.Gone then return end
	ball.Gone = true
	count -= 1
	if ball.Piece then ball.Piece:Destroy() end
	if ball.Body and ball.Body ~= ball.Piece then ball.Body:Destroy() end
end

local function Blob(size: number, colour: Color3): BasePart
	return Kit.Make("Part", { Name = "Blob", Shape = Enum.PartType.Ball, Size = Vector3.one * size, Color = colour, Material = Enum.Material.SmoothPlastic, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, Base.Holder())
end
function Gear.Ball(id: number, kind: string, from: Vector3, velocity: Vector3, since: number, lasts: number)
	local sums = GearSums.BALLS[kind]
	if not sums or count >= 60 or not Near(from, 900) then return end
	local piece: PVInstance? = if PIECES[kind] then Base.Piece(PIECES[kind]) else nil
	if not piece then piece = Blob(sums.Wide, if kind == "Superball" then rgb(196, 40, 28) elseif kind == "Paint" then Pick(Gear.PAINTS) else rgb(40, 40, 40)) end
	local ball: Flying = { Kind = kind, Sums = sums, Piece = piece, Body = nil, From = from, Velocity = velocity, Since = since, Last = from, Ends = os.clock() + lasts + 1.5, Spin = CFrame.identity, Tick = 0, Spark = nil, Gone = false }
	local hang = if piece and piece:IsA("Model") then piece.PrimaryPart else piece :: any
	if kind == "Bomb" and hang then
		local tip = hang:FindFirstChild("Fuse", true) or Kit.Make("Attachment", { Position = V(0, sums.Wide * 0.8, 0) }, hang)
		ball.Spark = Kit.Emitter("Fuse", tip, 26, Base.Low(), { Texture = STAR, LightEmission = 1, Brightness = 4, Color = ColorSequence.new(rgb(255, 214, 120), rgb(255, 120, 40)), Size = Fades(0, 0.5, 1, 0), Lifetime = NumberRange.new(0.15, 0.35),
			Speed = NumberRange.new(3, 9), SpreadAngle = Vector2.new(60, 60), Enabled = true })
	end
	flying[id] = ball
	count += 1
	Base.Every(function(_, dt)
		if ball.Gone then return true end
		if os.clock() > ball.Ends then
			flying[id] = nil
			Drop(ball)
			return true
		end
		local t = math.max(Base.Now() - ball.Since, 0)
		local to = if ball.Velocity == Vector3.zero then ball.From else GearSums.Where(sums, ball.From, ball.Velocity, t)

		local off = to - ball.Last
		if off.Magnitude > 0.01 and ball.Velocity ~= Vector3.zero then
			local hit = workspace:Raycast(ball.Last, off, solid)
			if hit and (ball.Last - ball.From).Magnitude > 1.5 then to = hit.Position + hit.Normal * sums.Wide / 2 end
		end
		ball.Last = to
		local going = GearSums.Going(sums, ball.Velocity, t)
		if kind ~= "Bomb" or ball.Velocity ~= Vector3.zero then
			local axis = V(going.Z, 0, -going.X)
			if axis.Magnitude > 1 then ball.Spin = CFrame.fromAxisAngle(axis.Unit, math.min(going.Magnitude / sums.Wide, 16) * dt) * ball.Spin end
		end
		if ball.Piece then ball.Piece:PivotTo(CFrame.new(to) * ball.Spin) end
		if kind == "Bomb" then
			ball.Tick += GearSums.Ticks(GearSums.LASTS.Fuse - (Base.Now() - since)) * dt
			if ball.Tick >= 1 then
				ball.Tick %= 1
				if hang and Near(to, 250) then Base.Say(CLICK, hang, { Loud = 0.7, Heard = 160, Near = 14, Speed = 1.6, Lasts = 0.15 }) end
				Glint(to + V(0, 1, 0), rgb(255, 90, 50), 3)
			end
		end
		return false
	end)
end
function Gear.BallOn(id: number, at: Vector3, velocity: Vector3, since: number)
	local ball = flying[id]
	if not ball then return end
	local hard = GearSums.Going(ball.Sums, ball.Velocity, since - ball.Since).Magnitude
	ball.From, ball.Velocity, ball.Since, ball.Last = at, velocity, since, at
	if Near(at, 300) and hard > 12 then
		if ball.Kind == "Superball" then Base.Say(SPRING, at, { Loud = math.clamp(hard / 90, 0.15, 0.9), Heard = 200, Near = 14, Speed = 1 + math.random() * 0.25, Lasts = 1 })
		else Base.Say(9113508185, at, { Loud = 0.3, Heard = 90, Near = 8, Speed = 2.2, Lasts = 0.3 }) end
	end
end
function Gear.BallOff(id: number)
	local ball = flying[id]
	flying[id] = nil
	if ball then Drop(ball) end
end
function Gear.Toss(character: Model?)
	local torso = Chest(character)
	if torso and Near(torso.Position) then Base.Say(12222216, torso, { Loud = 0.4, Heard = 100, Near = 10, Speed = 0.8, Lasts = 0.7 }) end
	Arm(character, 0.4, Chop(1.6, 0.06, 0.16, -0.4, 0.2, 0.4))
end
function Gear.Twang(from: Vector3)
	if Near(from) then Base.Say(SPRING, from, { Loud = 0.6, Heard = 120, Near = 10, Speed = 1.7, Lasts = 0.6 }) end
end



type Splat = { Part: BasePart, Decal: Decal, Host: BasePart?, Ends: number }
local splats: { Splat } = {}
local MOST, FADES = 80, 4
local drying = false
local function Dry()
	if drying then return end
	drying = true
	Base.Every(function()
		local now = os.clock()
		for i = #splats, 1, -1 do
			local one = splats[i]
			local left = one.Ends - now
			if left <= 0 or not one.Part.Parent or one.Host and not one.Host:IsDescendantOf(workspace) then
				one.Part:Destroy()
				table.remove(splats, i)
			elseif left < FADES then
				one.Decal.Transparency = 1 - left / FADES
			end
		end
		drying = #splats > 0
		return not drying
	end)
end
function Gear.Splat(at: Vector3, normal: Vector3, colour: number, host: Instance?)
	if not Near(at) then return end
	local tint = Gear.PAINTS[colour] or WHITE
	if #splats >= (if Base.Low() then MOST / 2 else MOST) then (table.remove(splats, 1) :: Splat).Part:Destroy() end
	local size = 1.7 + math.random() * 1.3
	local part = Kit.Part("Splat", V(size, size, 0.05), Base.Holder())
	part.CFrame = CFrame.lookAlong(at + normal * (0.03 + math.random() * 0.02), normal) * CFrame.Angles(0, 0, math.random() * 6.28)
	local decal = Kit.Make("Decal", { Texture = Pick(SPLATS), Color3 = tint, Face = Enum.NormalId.Front, ZIndex = 5 }, part)
	local on = if typeof(host) == "Instance" and host:IsA("BasePart") then host else nil
	if on and not on.Anchored then
		part.Massless = true
		Kit.Make("WeldConstraint", { Part0 = on, Part1 = part }, part)
		part.Anchored = false
	else
		on = nil
	end
	table.insert(splats, { Part = part, Decal = decal, Host = on, Ends = os.clock() + GearSums.LASTS.Splat })
	Dry()
	local point = Base.Point(at)
	point.CFrame = CFrame.lookAlong(at, normal) * CFrame.Angles(-math.pi / 2, 0, 0)
	Kit.Emitter("Drops", point, 0, false, { Texture = Kit.SOFT, LightEmission = 0, LightInfluence = 0.7, Brightness = 1, Color = ColorSequence.new(tint), Size = Fades(0, 0.35, 1, 0.1), Lifetime = NumberRange.new(0.25, 0.5), Speed = NumberRange.new(8, 18),
		SpreadAngle = Vector2.new(65, 65), Acceleration = V(0, -60, 0) }):Emit(if Base.Low() then 4 else 9)
	Base.Stop(point, 0.6)
	Base.Say("rbxasset://sounds/splat.wav", at, { Loud = 0.5, Heard = 120, Near = 10, Speed = 1.2 + math.random() * 0.3, Lasts = 0.6 })
end
function Gear.Puff(from: Vector3, _: Vector3, colour: number)
	if not Near(from) then return end
	Puff(from, (Gear.PAINTS[colour] or WHITE):Lerp(WHITE, 0.4), 2, 0.7, 6)
	Base.Say(PAINT, from, { Loud = 0.5, Heard = 160, Near = 12, Lasts = 0.6 })
end



function Gear.Set(at: Vector3)
	if not Near(at, 200) then return end
	Base.Say(CLICK, at, { Loud = 0.6, Heard = 70, Near = 8, Speed = 0.8, Lasts = 0.4 })
	Base.Ring(CFrame.new(at + V(0, 0.12, 0)), 7, 0.6, rgb(255, 70, 60), 0.7)
end
function Gear.Tripped(at: Vector3)
	if not Near(at) then return end
	Base.Ring(CFrame.new(at + V(0, 0.15, 0)), 34, 0.45, rgb(255, 238, 210), 0.8, Kit.CLOUD_RING)
	Puff(at + V(0, 1, 0), rgb(240, 236, 228), 16, 3.4, 26)
	Stars(at + V(0, 1.5, 0), rgb(255, 210, 90), 16, 46)
	Glint(at + V(0, 2, 0), rgb(255, 236, 190), 7)
	Base.Say(SPRING, at, { Loud = 1.6, Heard = 320, Near = 20, Speed = 0.55, Lasts = 2 })
	Base.Say(9113508185, at, { Loud = 1.6, Heard = 320, Near = 20, Speed = 0.7, Lasts = 1 })
	Blast.Shake(1.6 * math.max(1 - Base.Far(at) / 60, 0))
end
function Gear.Slip(at: Vector3)
	if not Near(at) then return end
	Base.Say(28976727, at, { Loud = 1.3, Heard = 200, Near = 16, Lasts = 2.5 })
	Puff(at, rgb(236, 226, 190), 5, 1.4, 9)
	local peel = Base.Piece("Banana")
	if not peel then return end
	local turn = math.random() * 6.28
	Base.Every(function(t)
		if t > 1.6 then peel:Destroy() return true end
		peel:PivotTo(CFrame.new(at + V(math.cos(turn) * t * 5, 1 + 24 * t - 42 * t * t, math.sin(turn) * t * 5)) * CFrame.Angles(t * 9, t * 5, 0))
		return false
	end)
end
local SKIDS = 1.15
function Gear.Skid(car: Instance?, at: Vector3, way: number)
	Gear.Slip(at)
	local chassis = car and car:FindFirstChild("Chassis", true)
	if not (car and chassis and chassis:IsA("BasePart")) then return end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if not (seat and seat:IsA("VehicleSeat") and seat:IsDescendantOf(car)) then return end

	Base.Every(function(t)
		if t >= SKIDS or not chassis.Parent or chassis.Anchored or not (seat :: VehicleSeat).Occupant then return true end
		local spin = chassis.AssemblyAngularVelocity
		chassis.AssemblyAngularVelocity = V(spin.X, math.sin(math.pi * t / SKIDS) * math.pi ^ 2 / SKIDS * (if way < 0 then -1 else 1), spin.Z)
		return false
	end)
end

function Gear.Laid(at: Vector3)
	if not Near(at, 250) then return end
	Base.Say(BASS, at, { Loud = 0.45, Heard = 110, Near = 10, Speed = 1.1 + math.random() * 0.4, Lasts = 0.5 })
end
local function Tumble(cframes: { CFrame }, size: Vector3, colour: Color3, material: Enum.Material, clear: number, from: Vector3?, lasts: number)
	local low = Base.Low()
	for i, at in cframes do
		if low and i % 2 == 0 then continue end
		local brick = Kit.Make("Part", { Name = "Brick", Size = size, CFrame = at, Color = colour, Material = material, Transparency = clear, CanTouch = false, CanQuery = false, CollisionGroup = "BulletCasings", CastShadow = not low }, Base.Holder())
		local away = if from then (at.Position - from) * 5 + V(0, 14, 0) else at.LookVector * (math.random() - 0.5) * 9 + V(0, 2, 0)
		brick.AssemblyLinearVelocity = away
		brick.AssemblyAngularVelocity = V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 9
		Base.Every(function(t)
			if t > lasts then brick:Destroy() return true end
			if t > lasts - 1 then brick.Transparency = clear + (1 - clear) * (t - lasts + 1) end
			return not brick.Parent
		end)
	end
end
function Gear.Fall(cframes: { CFrame }, colour: Color3)
	if #cframes == 0 or not Near(cframes[1].Position) then return end
	Tumble(cframes, GearSums.BRICK, colour, Enum.Material.Plastic, 0, nil, 3.5)
	Base.Say(9113508185, cframes[1].Position, { Loud = 1, Heard = 200, Near = 16, Speed = 0.8, Lasts = 1.2 })
	Puff(cframes[1].Position, rgb(220, 214, 204), 8, 3, 10)
end



local COLD = rgb(150, 224, 255)
function Gear.Ray(character: Model?, to: Vector3, hit: boolean)
	local torso = Chest(character)
	if not torso or not Near(torso.Position) then return end
	local tip = Muzzle(character)
	local from = if tip then tip.WorldPosition else torso.Position + V(0, 1, 0)
	local wire, free = Base.Wire(8, COLD, true)
	Base.Every(function(t)
		if t > 0.35 then free() return true end
		wire:Set(Kit.Jagged(from, to, 8, 0.012, math.floor(t * 30)), 0.35, 0.25, 1 - t / 0.35)
		return false
	end)
	local point = Base.Point(to)
	Kit.Emitter("Snow", point, 0, false, { Texture = STAR, LightEmission = 0.8, Brightness = 2, Color = ColorSequence.new(rgb(230, 248, 255)), Size = Fades(0, 0.7, 1, 0), Lifetime = NumberRange.new(0.4, 1), Speed = NumberRange.new(6, 20),
		SpreadAngle = Vector2.new(180, 180), Drag = 3, Acceleration = V(0, -10, 0) }):Emit(if hit then 24 else 8)
	Base.Stop(point, 1.2)
	Glint(to, COLD, if hit then 4 else 2)
	Base.Say(25605447, torso, { Loud = 0.9, Heard = 220, Near = 16, Lasts = 2 })
end
function Gear.Crack(at: Vector3, character: Model?)
	if not Near(at) then return end
	local size = if character and character.Parent then character:GetScale() else 1
	local shards = {}
	for i = 1, 14 do
		table.insert(shards, CFrame.new(at + V((i % 3 - 1) * 1.6, (i % 4 - 1.5) * 1.5, (i % 2 - 0.5) * 2.4) * size) * CFrame.Angles(i, i * 2, i * 3))
	end
	for i, shard in shards do Tumble({ shard }, V(0.7 + i % 3 * 0.5, 0.9 + i % 4 * 0.35, 0.22) * size, rgb(200, 236, 255), Enum.Material.Glass, 0.4, at - V(0, 1, 0), 2.2) end
	Puff(at, rgb(226, 244, 255), 10, 2.6, 14)
	Base.Say("rbxasset://sounds/Glassbreak.wav", at, { Loud = 0.9, Heard = 220, Near = 16, Speed = 1.1, Lasts = 1.6 })
end



function Gear.Hammer(character: Model?)
	local torso = Chest(character)
	if torso and Near(torso.Position) then Base.Say(12222216, torso, { Loud = 0.7, Heard = 120, Near = 12, Speed = 0.6, Lasts = 0.8 }) end
	Arm(character, 0.62, Chop(2.1, 0.13, 0.22, -0.6, 0.36, 0.62))
end
function Gear.Bonk(at: Vector3, flat: boolean)
	if not Near(at) then return end
	Base.Say(34365495, at, { Loud = if flat then 1.5 else 0.7, Heard = 260, Near = 18, Lasts = 1.5 })
	if not flat then return end
	Base.Ring(CFrame.new(at - V(0, 2.7, 0)), 20, 0.4, rgb(244, 236, 220), 0.8, Kit.CLOUD_RING)
	Stars(at + V(0, 1, 0), rgb(255, 224, 90), 16, 30)
	Puff(at - V(0, 2, 0), rgb(232, 226, 214), 8, 2, 20)
	Base.Say(BASS, at, { Loud = 1.2, Heard = 260, Near = 18, Speed = 0.6, Lasts = 1 })
	Blast.Shake(1.4 * math.max(1 - Base.Far(at) / 50, 0))
end
function Gear.Boing(at: Vector3)
	if not Near(at) then return end
	Base.Say(SPRING, at, { Loud = 1.4, Heard = 240, Near = 16, Speed = 0.7, Lasts = 1.8 })
	Stars(at, rgb(255, 240, 170), 8, 18)
end



function Gear.Poof(at: Vector3)
	if not Near(at) then return end
	Puff(at, rgb(238, 226, 255), 14, 4, 16)
	Stars(at, rgb(255, 226, 130), 14, 22)
	Base.Say(11895500, at, { Loud = 0.8, Heard = 180, Near = 16, Speed = 0.6, Lasts = 1 })
end
local FIZZ = { Giant = rgb(120, 230, 90), Tiny = rgb(255, 150, 220), Swap = rgb(120, 170, 255), Off = rgb(240, 240, 240) }
function Gear.Fizz(character: Model?, name: string)
	local torso = Chest(character)
	if not torso or not Near(torso.Position) then return end
	local colour = FIZZ[name] or WHITE
	Puff(torso.Position, colour, 14, 3 * (character :: Model):GetScale(), 12)
	Stars(torso.Position, colour:Lerp(WHITE, 0.4), 12, 20)
	if name == "Off" then Base.Say(11895500, torso, { Loud = 0.7, Heard = 160, Near = 14, Speed = 0.8, Lasts = 1 })
	else Base.Say(10722059, torso, { Loud = 0.9, Heard = 160, Near = 14, Lasts = 2.5, Speed = if name == "Tiny" then 1.5 elseif name == "Giant" then 0.7 else 1 }) end
end

local DANCES = { 182435998, 182491037, 182491065 }
type Party = { Stop: () -> () }
local parties: { [any]: Party } = {}
function Gear.Dance(by: Instance?, at: Vector3, bodies: { Model }, seconds: number)
	local whose = by or script
	Gear.DanceOff(whose)
	local over = false
	local track: AnimationTrack? = nil
	local mine = player.Character
	local animator = if mine and table.find(bodies, mine) then mine:FindFirstChildWhichIsA("Animator", true) else nil
	if animator then
		local animation = Instance.new("Animation")
		animation.AnimationId = "rbxassetid://" .. DANCES[player.UserId % #DANCES + 1]
		local new = animator:LoadAnimation(animation)
		new.Priority, new.Looped = Enum.AnimationPriority.Action4, true
		new:Play(0.2)
		track = new
	end
	local song: Sound? = nil
	local floor = Base.Under(at, 30)
	local spots: { any } = {}
	if Near(at) then
		song = Base.Say(27808972, at, { Loud = 0.9, Heard = 160, Near = 24, Loop = true })

		for i = 1, if Base.Low() then 3 else 6 do
			local flat = Kit.Flat("Disco", 9, Kit.SOFT, Enum.NormalId.Top, 1.6, Base.Holder())
			flat.Image.ImageColor3 = Gear.PAINTS[i]
			table.insert(spots, flat)
		end
	end
	local function Stop()
		if over then return end
		over = true
		if parties[whose] and parties[whose].Stop == Stop then parties[whose] = nil end
		if track then track:Stop(0.3) end
		if song then Base.Hush(song, 0.6) end
		for _, flat in spots do flat.Part:Destroy() end
	end
	parties[whose] = { Stop = Stop }
	Base.Every(function(t)
		if over then return true end
		if t >= seconds or mine and animator and player.Character ~= mine then Stop() return true end
		if floor then
			local solidity = 0.5 * math.min(t, 1, (seconds - t) * 2)
			for i, flat in spots do
				local angle = i / #spots * 6.28 + t * 0.9
				local reach = 7 + 5 * math.sin(t * 0.8 + i * 1.7)
				Kit.Lay(flat, CFrame.new(floor.Position + V(math.cos(angle) * reach, 0.12 + i * 0.01, math.sin(angle) * reach)), 10, solidity)
			end
		end
		return false
	end)
end
function Gear.DanceOff(by: Instance?)
	if by == nil then
		for _, party in table.clone(parties) do party.Stop() end
	elseif parties[by] then
		parties[by].Stop()
	end
end



local ropes: { [Model]: () -> () } = {}
local LINE = rgb(66, 58, 50)
local function Line(character: Model, at: Vector3): (Beam?, () -> ())
	local torso = Chest(character)
	if not torso then return nil, function() end end
	local tip = Muzzle(character)
	local from = tip or Kit.Make("Attachment", { Position = V(1.5, 0, -1) }, torso)
	local far = Base.Point(if tip then tip.WorldPosition else torso.Position)
	local beam = Kit.Make("Beam", { Attachment0 = from, Attachment1 = far, Width0 = 0.16, Width1 = 0.16, FaceCamera = true, Segments = 1, LightInfluence = 1, LightEmission = 0, Color = ColorSequence.new(LINE), Transparency = NumberSequence.new(0) }, far)
	local hook = Base.Piece("Claw")
	local start = far.Position
	Base.Every(function(t)
		if not far.Parent then return true end
		local share = math.min(t / 0.14, 1)
		far.Position = start:Lerp(at, share)
		if hook and hook.Parent then hook:PivotTo(CFrame.lookAt(far.Position, far.Position + (at - start).Unit)) end
		return share >= 1
	end)
	return beam, function()
		far:Destroy()
		if hook then hook:Destroy() end
		if not tip then from:Destroy() end
	end
end
function Gear.Rope(character: Model?, at: Vector3, seconds: number)
	local torso = Chest(character)
	if not (character and torso) then return end
	Gear.RopeOff(character)
	Base.Say(16211041, torso, { Loud = 0.8, Heard = 200, Near = 14, Lasts = 1.2 })
	Base.After(0.14, function() Base.Say(16211030, at, { Loud = 0.8, Heard = 200, Near = 14, Lasts = 1 }) end)
	local _, off = Line(character, at)
	ropes[character] = off
	Base.After(seconds + 1, function() if ropes[character] == off then Gear.RopeOff(character) end end)
	local gone: RBXScriptConnection
	gone = character.AncestryChanged:Connect(function()
		if character:IsDescendantOf(workspace) then return end
		gone:Disconnect()
		if ropes[character] == off then Gear.RopeOff(character) end
	end)
end
function Gear.RopeOff(character: Model?)
	if not character or not ropes[character] then return end
	ropes[character]()
	ropes[character] = nil
end
function Gear.Miss(character: Model?, at: Vector3)
	local torso = Chest(character)
	if not (character and torso) or not Near(torso.Position) then return end
	Base.Say(16211041, torso, { Loud = 0.5, Heard = 120, Near = 12, Speed = 1.3, Lasts = 0.8 })
	local off = at - torso.Position
	local _, away = Line(character, torso.Position + off.Unit * math.min(off.Magnitude, 60))
	Base.After(0.25, away)
end



function Gear.Clean()
	for _, splat in splats do splat.Part:Destroy() end
	table.clear(splats)
	for id, ball in table.clone(flying) do
		flying[id] = nil
		Drop(ball)
	end
	Gear.DanceOff(nil)
	for character in table.clone(ropes) do Gear.RopeOff(character) end
	for _, thing in Base.Holder():GetChildren() do if thing.Name == "Brick" then thing:Destroy() end end
end

return Gear
