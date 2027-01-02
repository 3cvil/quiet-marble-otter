



local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Shot = require(script.Parent:WaitForChild("StudioShot"))
local Sting = require(script.Parent:WaitForChild("StudioSting"))

local StudioIntro = {}

local C = Color3.fromRGB
local HOLD = "StudioScene"
local STEP = "StudioIntroScene"
local PRIORITY = Enum.RenderPriority.Last.Value + 1000
local PLACE = Vector3.new(-8000, 3000, 0)
local AWAY = CFrame.new(0, -400, 0)
local LOAD_MAX, WARM_MAX = 32, 5


local SHOWN_FOR, SHOWN_MAX, QUEUE = 3, 24, 4
local SKY_FRAMES = 90
local PLAY_MAX = 16

local LIGHT = { ClockTime = 8.4, Brightness = 0.8, ExposureCompensation = 0.35, GlobalShadows = true,
	Ambient = C(40, 47, 58), OutdoorAmbient = C(66, 76, 92), ColorShift_Top = C(0, 8, 20) }
local AIR = { Density = 0.7, Offset = 0, Color = C(96, 108, 124), Decay = C(40, 46, 56), Glare = 0, Haze = 10 }

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FLASH = "rbxassetid://128864166444780"
local CHIPS = "rbxassetid://80011574212750"


local SOUNDS = {
	{ 0, 9112781510, 2, 9, 1.1, 0.7 },
	{ 1.05, 9125738421, 0.35, 3.2, 0.7, 0.9 },
	{ 3.60, 9120964148, 1.5, 3.2, 0.42 },
	{ 4.55, 9114518577, 0, 1.5, 1.3, 0.8 },
	{ 4.95, 107073250463751, 0, 0.75, 0.22 },
	{ 5.00, 9126239555, 1, 1.5, 0.45 },
	{ 5.18, 9120801590, 0, 0.3, 0.55 },
	{ 5.30, 9120957463, 0, 2.2, 0.36 },
	{ 5.45, 9125404320, 0, 1.6, 0.42 },
	{ 5.77, 1843025542, 0, 2.65, 0.34 },
	{ 5.90, 9114034583, 0, 1.6, 0.45 },
}
local BITES = { { 9120962912, 0.6 }, { 9120962910, 1.1 } }
local THUMP = 103790211567096

local function New(class, props)
	local instance = Instance.new(class)
	for key, value in props do
		if key ~= "Parent" then instance[key] = value end
	end
	instance.Parent = props.Parent
	return instance
end


local source: Model? = nil
local loaded, finished = false, false
local shotSounds: { Sound } = {}
local gunFX: any = nil

local function Sounds(): { Sound }
	local list = {}
	for _, entry in SOUNDS do table.insert(list, New("Sound", { SoundId = "rbxassetid://" .. entry[2] })) end
	for _, entry in BITES do table.insert(list, New("Sound", { SoundId = "rbxassetid://" .. entry[1] })) end
	table.insert(list, New("Sound", { SoundId = "rbxassetid://" .. THUMP }))
	return list
end




local rehearsal: ViewportFrame? = nil
local function Rehearse(found: Model, under: Instance)
	local view = New("ViewportFrame", { Name = "StudioRehearsal", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 0, Parent = under })
	local copy = found:Clone()
	copy:PivotTo(CFrame.new())
	for _, object in copy:GetDescendants() do
		if object:IsA("MeshPart") then object.Transparency = 0 end
	end
	copy.Parent = view
	local lens = New("Camera", { FieldOfView = 70, Parent = view })
	view.CurrentCamera = lens
	rehearsal = view
	local from, quiet, views = os.clock(), 0, { CFrame.lookAt(Vector3.new(0.7, 5, 12), Vector3.new(0, 4.5, 0)), CFrame.lookAt(Vector3.new(4, 22, 60), Vector3.new(0, 6, 0)),
		CFrame.lookAt(Vector3.new(0, 7, 20), Vector3.new(0, 14, 0)) }
	local turn = 0
	while view.Parent do
		local spent = os.clock() - from
		if ContentProvider.RequestQueueSize <= QUEUE then quiet += 1 else quiet = 0 end
		if (spent > SHOWN_FOR and quiet >= 5) or spent > SHOWN_MAX then return end
		turn = turn % #views + 1
		lens.CFrame = views[turn]
		task.wait(0.2)
	end
end



function StudioIntro.Preload(under: Instance)
	if not game:IsLoaded() then game.Loaded:Wait() end
	local found = ReplicatedStorage:FindFirstChild("StudioScene")
	if not found then
		Sting.Preload()
		finished = true
		return
	end
	while #found:GetDescendants() < found:GetAttribute("Count") do task.wait(0.1) end
	local must, more = {}, Sounds()
	for _, object in found:GetDescendants() do
		local scenery = object:FindFirstAncestor("Set") or object:FindFirstAncestor("Extra")
		table.insert(if object:IsA("MeshPart") and not scenery then must else more, object)
	end
	local missing = nil
	ContentProvider:PreloadAsync(must, function(id, status)
		if status ~= Enum.AssetFetchStatus.Success then missing = id end
	end)
	if missing then
		warn("Studio intro: didn't download", missing)
		Sting.Preload()
		finished = true
		return
	end
	task.spawn(function() ContentProvider:PreloadAsync(more) end)
	local GunSounds = require(ReplicatedStorage:WaitForChild("GunSounds"))
	for i = 1, 4 do shotSounds[i] = GunSounds.Make(GunSounds.ProfileNamed("Benelli M4")) end
	local last: { Instance } = { shotSounds[1] }
	local got, module = pcall(function() return require(ReplicatedStorage:WaitForChild("GunFX")) :: any end)
	if got then gunFX = module else warn("Studio intro: no gun effects", module) end
	for _, id in { FLASH, found:GetAttribute("Chips") or CHIPS } do table.insert(last, New("ImageLabel", { Image = id })) end
	Rehearse(found, under)
	ContentProvider:PreloadAsync(more)
	ContentProvider:PreloadAsync(last)
	source, loaded = found, true
	finished = true
end



local asked, waited = os.clock(), 0
function StudioIntro.Ready(): boolean
	local now = os.clock()
	asked, waited = now, waited + math.min(now - asked, 0.25)
	return finished or waited > LOAD_MAX
end


local function Same(a, b)
	if type(a) == "number" then return math.abs(a - b) < 1e-3 end
	return a == b
end



local function Hold(ours: { [Instance]: boolean })
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local camera = workspace.CurrentCamera
	local wanted, saved = {}, {}
	local function Want(object: Instance, values)
		wanted[object], saved[object] = table.clone(values), {}
		for key in values do saved[object][key] = (object :: any)[key] end
	end
	Want(Lighting, LIGHT)
	Want(SoundService, { AmbientReverb = Enum.ReverbType.Forest })
	local cameraWas = { CameraType = camera.CameraType, FieldOfView = camera.FieldOfView, CFrame = camera.CFrame }
	local off: { [Instance]: boolean } = {}
	local view, lens = camera.CFrame, camera.FieldOfView

	local hold = {}
	function hold.Look(cf: CFrame, fov: number) view, lens = cf, fov end
	function hold.Expose(amount: number) wanted[Lighting].ExposureCompensation = amount end
	function hold.Enforce()
		local air = Lighting:FindFirstChildOfClass("Atmosphere")
		if air and not wanted[air] then Want(air, AIR) end
		for object, values in wanted do
			for key, value in values do
				if not Same((object :: any)[key], value) then (object :: any)[key] = value end
			end
		end
		camera = workspace.CurrentCamera
		for _, holder in { Lighting :: Instance, camera } do
			for _, effect in holder:GetChildren() do
				if effect:IsA("PostEffect") and effect.Enabled and not ours[effect] then
					effect.Enabled = false
					off[effect] = true
				end
			end
		end
		for _, screen in playerGui:GetChildren() do
			if screen:IsA("ScreenGui") and screen.Enabled and not ours[screen] then
				screen.Enabled = false
				off[screen] = true
			end
		end
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = lens
		camera.CFrame, camera.Focus = view, view * CFrame.new(0, 0, -20)
	end
	function hold.Release()
		for object, values in saved do
			for key, value in values do (object :: any)[key] = value end
		end
		for object in off do
			if object.Parent then (object :: any).Enabled = true end
		end
		camera = workspace.CurrentCamera
		camera.FieldOfView, camera.CFrame, camera.CameraType = cameraWas.FieldOfView, cameraWas.CFrame, cameraWas.CameraType
		Lighting:SetAttribute(HOLD, nil)
	end
	Lighting:SetAttribute(HOLD, true)
	return hold
end


local function Points(...: number): NumberSequence
	local values, points = { ... }, {}
	for i, value in values do points[i] = NumberSequenceKeypoint.new((i - 1) / (#values - 1), value) end
	return NumberSequence.new(points)
end


local function Particles(scene: Model, stage: CFrame, weak: boolean)
	local function At(position: Vector3, size: Vector3, toward: Vector3): BasePart
		return New("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = size,
			CFrame = stage * CFrame.lookAt(position, position + toward), Parent = scene })
	end
	local function Emitter(props)
		props.Enabled, props.EmissionDirection, props.LightInfluence = false, Enum.NormalId.Front, 1
		return New("ParticleEmitter", props)
	end
	local cut = At(Shot.HINGE + Vector3.new(-0.3, 0.3, 0.2), Vector3.new(1.6, 0.6, 0.2), Vector3.new(-0.35, 0.5, 1))
	local function Splinters(from: Color3, to: Color3, small: number, large: number)
		return Emitter({ Texture = scene:GetAttribute("Chips") or CHIPS, Color = ColorSequence.new(from, to),
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random, FlipbookStartRandom = true,
			FlipbookFramerate = NumberRange.new(0), Squash = NumberSequence.new(1.2),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, (small + large) / 2, (large - small) / 2), NumberSequenceKeypoint.new(1, (small + large) / 2, (large - small) / 2) }),
			Transparency = Points(0, 0, 0, 0, 1), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-700, 700),
			Lifetime = NumberRange.new(0.9, 1.2), Speed = NumberRange.new(7, 24), SpreadAngle = Vector2.new(60, 50), Acceleration = Vector3.new(0, -35, 0), Parent = cut })
	end
	local function Dust(from: number, to: number, clear: number, life: number, colour: Color3, speed: number, part: BasePart)
		return Emitter({ Texture = SMOKE, Color = ColorSequence.new(colour), Size = Points(from, to), Transparency = Points(clear, (1 + clear) / 2, 1),
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-25, 25), Lifetime = NumberRange.new(life * 0.8, life),
			Speed = NumberRange.new(speed * 0.5, speed), SpreadAngle = Vector2.new(30, 20), Drag = 2, Parent = part })
	end
	local wood, bark = Splinters(C(222, 112, 58), C(236, 150, 92), 0.15, 0.45), Splinters(C(78, 66, 63), C(106, 97, 96), 0.4, 0.95)
	local chunks, splinters = Splinters(C(196, 98, 52), C(222, 126, 74), 0.7, 1.15), Splinters(C(222, 112, 58), C(236, 150, 92), 0.3, 0.8)
	local puff = Dust(1.2, 4, 0.62, 0.6, C(214, 120, 70), 3, cut)
	local sides = {}
	for _, side in { -1, 1 } do
		table.insert(sides, Dust(3, 9, 0.6, 1.2, C(92, 92, 98), 6, At(Vector3.new(side * 2.2, 0.6, 11), Vector3.new(10, 0.4, 0.4), Vector3.new(side, 0.25, 0))))
	end
	local leaves = scene:GetAttribute("LeafBits")
	local fall = leaves and Emitter({ Texture = leaves, Color = ColorSequence.new(C(120, 84, 66)), FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
		FlipbookStartRandom = true, FlipbookFramerate = NumberRange.new(0), Size = NumberSequence.new(0.45), Transparency = Points(0, 0, 0, 0, 1),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90), Lifetime = NumberRange.new(2.2, 2.8), Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, -3, 0), Parent = At(Vector3.new(0, 15, 6), Vector3.new(26, 1, 6), Vector3.new(0, -1, 0.01)) })
	return {
		Shot = function(bite: { number })
			local turn = math.rad(bite[1])
			local out = Vector3.new(-math.sin(turn), 0, math.cos(turn))
			local from = out * 1.35 + Vector3.new(0.3, bite[2], 0)
			cut.CFrame = stage * CFrame.lookAt(from, from + out * 0.6 + Vector3.new(0, 0.4, 0.5))
			wood:Emit(if weak then 9 else 20)
			chunks:Emit(if weak then 3 else 6)
			bark:Emit(if weak then 3 else 6)
			puff:Emit(if weak then 2 else 4)
		end,
		Break = function() splinters:Emit(if weak then 8 else 14) end,
		Land = function()
			for _, dust in sides do dust:Emit(if weak then 3 else 7) end
			if fall then fall:Emit(if weak then 8 else 16) end
		end,
	}
end


local function Forest(black: Frame, ours: { [Instance]: boolean }, made, close: () -> ())
	local still = GuiService.ReducedMotionEnabled

	local scene = (source :: any):Clone()
	made.Hold = Hold(ours)
	for _, effect in {
		New("ColorCorrectionEffect", { Contrast = 0.12, Saturation = -0.25, TintColor = C(226, 234, 248) }),
		New("BloomEffect", { Intensity = 0.5, Size = 30, Threshold = 1.3 }),
		New("DepthOfFieldEffect", { FarIntensity = 0.35, NearIntensity = 0, FocusDistance = 14, InFocusRadius = 14 }),
	} do
		ours[effect] = true
		effect.Parent = Lighting
		table.insert(made, effect)
	end
	made.Hold.Enforce()

	local sun = Lighting:GetSunDirection()
	local stage = CFrame.new(PLACE) * CFrame.Angles(0, math.atan2(sun.X, sun.Z) - math.rad(-48), 0)
	scene:PivotTo(stage)
	table.insert(made, scene)
	table.insert(made, source)
	scene.Parent = workspace

	local bands = {}
	for _, band in scene.Bands:GetChildren() do bands[tonumber(band.Name)] = band end
	local hands, gun = scene.Hands, scene.Hands:FindFirstChildOfClass("Model")
	local arms, offsets, places = {}, {}, {}
	for _, part in hands:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(arms, part)
			table.insert(offsets, hands:GetPivot():ToObjectSpace(part.CFrame))
		end
	end
	local swapped = nil
	local function Pose(t: number, view: CFrame)
		local hits, broken, after = Shot.Hits(t), t >= Shot.BREAK, t >= Shot.COVER
		for i, band in bands do band.Transparency = if i == hits and not broken then 0 else 1 end
		scene.StumpTop.Transparency = if broken then 0 else 1
		scene.Fall.Butt.Transparency = if broken then 0 else 1
		for _, litter in scene.Litter:GetChildren() do litter.Transparency = if hits >= litter:GetAttribute("Hits") then 0 else 1 end
		local fall = stage * Shot.Fall(t)
		scene.Fall:PivotTo(fall)
		scene.Crown:PivotTo(if after then stage * AWAY else fall)
		if after ~= swapped then
			swapped = after
			scene.Letters:PivotTo(if after then stage else stage * AWAY)
			if after then hands:PivotTo(stage * AWAY) end
		end
		if not after then
			local turn = stage * view * Shot.Gun(t, still)
			for i, offset in offsets do places[i] = turn * offset end
			workspace:BulkMoveTo(arms, places, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end


	local events = {}
	local group = New("SoundGroup", { Parent = SoundService })
	table.insert(made, group)
	local function Play(at: number, sound: Sound)
		sound.SoundGroup, sound.Parent = group, group
		table.insert(events, { At = at, Do = function() sound:Play() end })
	end
	local function Clip(id: number, from: number, to: number, volume: number, speed: number?): Sound
		return New("Sound", { SoundId = "rbxassetid://" .. id, PlaybackRegionsEnabled = true, PlaybackRegion = NumberRange.new(from, to),
			Volume = volume, PlaybackSpeed = speed or 1 })
	end
	for _, entry in SOUNDS do Play(entry[1], Clip(entry[2], entry[3], entry[4], entry[5], entry[6])) end
	local weak = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local particles
	local muzzle = gun.Muzzle
	local flash = New("ParticleEmitter", { Texture = FLASH, Enabled = false, LightEmission = 1, LightInfluence = 0, Size = Points(1.6, 2.6, 2), ZOffset = 0.6, Lifetime = NumberRange.new(0.06),
		Speed = NumberRange.new(0), LockedToPart = true, Rotation = NumberRange.new(0, 360), FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2,
		FlipbookMode = Enum.ParticleFlipbookMode.Random, FlipbookStartRandom = true, FlipbookFramerate = NumberRange.new(0), Parent = muzzle })
	local glow = New("PointLight", { Color = C(255, 200, 130), Range = 26, Brightness = 5, Enabled = false, Parent = muzzle })
	for i, at in Shot.SHOTS do
		local sound = shotSounds[i % #shotSounds + 1]
		if sound then
			sound.SoundGroup, sound.Parent = group, group
			table.insert(events, { At = at, Do = function() sound:Play() end })
		end
		Play(at, Clip(THUMP, 0, 0.45, 0.35))
		local bite = BITES[i % 2 + 1]
		Play(at - 0.01, Clip(bite[1], 0, 0.7, bite[2] * (if i == #Shot.SHOTS then 1.25 else 1)))
		table.insert(events, { At = at, Do = function()
			particles.Shot(Shot.BITES[i])
			if still then return end
			if gunFX then gunFX.Staged(gun) end
			flash:Emit(1)
			glow.Enabled = true
			task.delay(0.045, function() glow.Enabled = false end)
		end })
	end
	table.insert(events, { At = Shot.BREAK, Do = function() particles.Break() end })
	table.insert(events, { At = Shot.LAND, Do = function() particles.Land() end })
	table.sort(events, function(a, b) return a.At < b.At end)
	local nextEvent = 1

	local playing = false
	local function Draw(t: number)
		local size = workspace.CurrentCamera.ViewportSize
		local view, fov = Shot.Camera(t, size.X / size.Y, still)
		Pose(t, view)
		made.Hold.Look(stage * view, fov)
		if not still then made.Hold.Expose(LIGHT.ExposureCompensation + Shot.Exposure(t)) end
		if playing then black.BackgroundTransparency = Shot.Black(t, still) end
		group.Volume = 1 - Shot.Fade(t)
		made.Hold.Enforce()
	end




	local warm = { 7, 7, 7, 3.95, 5.15, 5.47, 5.52, 5.75 }
	for _, at in Shot.SHOTS do table.insert(warm, at) end
	local t, frame, broke = 0, 0, nil
	RunService:BindToRenderStep(STEP, PRIORITY, function(dt)
		if broke then return end
		local ok, problem = pcall(function()
			if playing then t = Shot.Next(t, dt) else frame += 1 end
			made.T = t
			Draw(if playing then t elseif frame <= SKY_FRAMES - 20 then warm[(frame - 1) % #warm + 1] else 0)
			while playing and events[nextEvent] and events[nextEvent].At <= t do
				events[nextEvent].Do()
				nextEvent += 1
			end
		end)
		if not ok then broke = problem end
	end)
	local function Frame(): number
		local dt = RunService.PreRender:Wait()
		if broke then error(broke, 0) end
		return dt
	end
	local from, steady = os.clock(), 0
	repeat
		local dt = Frame()
		if frame > SKY_FRAMES - 20 then steady = if dt < 0.05 then steady + 1 else 0 end
	until (steady >= 10 and frame >= SKY_FRAMES and ContentProvider.RequestQueueSize <= QUEUE) or os.clock() - from > WARM_MAX
	if steady < 10 then
		weak = true
		scene.Extra:Destroy()
	end
	particles = Particles(scene, stage, weak)
	close()
	playing = true
	while t < Shot.LENGTH do Frame() end
end



local function Within(run: () -> ()): boolean
	local done, ok, problem = false, false, nil
	local thread = task.spawn(function()
		ok, problem = pcall(run)
		done = true
	end)
	local spent = 0
	while not done and spent < PLAY_MAX do spent += math.min(RunService.Heartbeat:Wait(), 0.1) end
	if not done then
		pcall(task.cancel, thread)
		problem = "took too long"
	end
	if not ok then warn("Studio intro:", problem) end
	return ok
end



function StudioIntro.Play(black: Frame, ours: { [Instance]: boolean }, close: () -> ())
	local seen = false
	if rehearsal then rehearsal:Destroy() end
	if not finished then task.spawn(Sting.Preload) end
	if loaded then
		local made: any = {}
		local ok = Within(function() Forest(black, ours, made, close) end)
		RunService:UnbindFromRenderStep(STEP)
		black.BackgroundTransparency = 0
		RunService.PreRender:Wait()
		if made.Hold then made.Hold.Release() end
		for _, object in made do
			if typeof(object) == "Instance" then object:Destroy() end
		end
		loaded = false
		seen = ok or (made.T or 0) > 6.6
	end
	if not seen then
		close()
		Within(function() Sting.Play(black) end)
		black:ClearAllChildren()
	end
end

return StudioIntro
