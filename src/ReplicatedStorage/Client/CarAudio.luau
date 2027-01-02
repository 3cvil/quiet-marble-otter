





local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Client = script.Parent
local CarEngineSound = require(Client:WaitForChild("CarEngineSound"))
local CarExhaust = require(Client:WaitForChild("CarExhaust"))
local CarRumble = require(Client:WaitForChild("CarRumble"))
local CarSense = require(Client:WaitForChild("CarSense"))
local Doppler = require(Client:WaitForChild("Doppler"))

local HEAR = 260
local LOOK_EVERY = 0.5
local CLOSE, FAR_EVERY = 60, 1 / 15

local FADE_IN, FADE_OUT = 0.3, 0.25
local FOLLOW = 14
local MIX_IN = 2.5
local CHANGE_DIP, CHANGE_MORE = 0.35, 0.06
local NEAR = { Stock = 14, Sport = 25, Straight = 40 }
local NOTE = { Stock = 1, Sport = 0.97, Straight = 0.93 }
local SHARE = { Stock = 1, Sport = 0.9, Straight = 0.75 }



local WANDER, FLUTTER, SWELL = 0.02, 0.007, 0.12
local function Wander(seed: number, revs: number): (number, number)
	local t, much = os.clock(), 0.4 + 0.6 * math.clamp(revs, 0, 1)
	local slow = math.noise(t * 0.45, seed) * 2
	return 1 + (slow * WANDER + math.noise(t * 5, seed + 9) * 2 * FLUTTER) * much, 1 + (slow * 0.5 + math.noise(t * 1.3, seed + 17)) * SWELL * much
end

local SHIFT = { Id = 5565325193, Volume = 0.16 }
local SPOOL = { Id = 123158775634633, Volume = 0.22 }
local BLOW_OFF = { Id = 107658438602417, Volume = 1.6 }
local BOOST_UP, BOOST_DOWN, BLOWS_AT = 1.7, 2.6, 0.45

local KNOCK_EVERY = 0.1
local SPRING_FROM, SPRING_VOLUME = 15, 1 / 50
local CRASH_FROM, CRASH_VOLUME = 400, 1 / 800



local stock = Instance.new("SoundGroup")
stock.Name, stock.Volume, stock.Parent = "CarEngines", 1, SoundService
local function Group(exhaust: string): SoundGroup
	local special = SoundService:FindFirstChild("Exhaust" .. exhaust)
	return if special and special:IsA("SoundGroup") then special else stock
end

local function Set(sound: Sound, volume: number, pitch: number?)
	if math.abs(sound.Volume - volume) > 0.004 then sound.Volume = volume end
	if pitch and math.abs(sound.PlaybackSpeed - pitch) > 0.004 then sound.PlaybackSpeed = pitch end
	local on = volume > 0.004
	if sound.Playing ~= on then sound.Playing = on end
end

return function(module: ModuleScript)
	local fx = module.Parent
	local scripts = fx.Parent.Parent
	local Constants = require(scripts.Constants)
	local getSuspensionLength = require(fx.getSuspensionLength)
	local playRandomPlayer = require(fx.playRandomPlayer)

	local rig = scripts.Parent
	local car = rig.Parent :: Model
	local chassis = rig.Chassis :: BasePart
	local engine = rig.Engine
	local players = chassis:WaitForChild("Audio").Players
	local startup, shutdown, loop = players.Engine.EngineStartupPlayer, players.Engine.EngineShutdownPlayer, players.Engine.EngineLoopPlayer
	local springs, crashes = players.Suspension:GetChildren(), players.Collision:GetChildren()

	local loopVolume, loopSpeed = loop.Volume, loop.PlaybackSpeed
	local factor = engine:GetAttribute("EngineSoundFactor") or 2
	if factor == 0 then factor = math.huge end

	local seed = math.random() * 100
	local running, close = false, true
	local bend = Doppler.New()
	local step: RBXScriptConnection? = nil
	local since, judged = 0, 0
	local lastLength, lengths = 0, 0
	local lastSpeed, speeds = 0, 0
	local alive = 0


	local plan: any = nil
	local layers: { Sound } = {}
	local volumes: { number }, pitches: { number } = {}, {}
	local mixed = 0
	local ready, full = false, false
	local exhaust = ""
	local shiftedAt, dip = 0, 0
	local lastRevs = 0
	local boost = 0
	local extras: { [string]: Sound } = {}

	local function Make(id: number, looped: boolean): Sound
		local sound = Instance.new("Sound")
		sound.Name, sound.SoundId, sound.Looped, sound.Volume = "EngineLayer", "rbxassetid://" .. id, looped, 0
		sound.RollOffMode, sound.RollOffMinDistance, sound.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, NEAR.Stock, HEAR
		sound.SoundGroup = Group("Stock")
		sound.Parent = players.Engine
		return sound
	end
	local function Extra(what: { Id: number, Volume: number }, name: string, looped: boolean): Sound
		local sound = extras[name] or Make(what.Id, looped)
		sound.Name, extras[name] = name, sound
		return sound
	end


	local function Pipe()
		local fitted = car:GetAttribute("Exhaust") or "Stock"
		if not NEAR[fitted] then fitted = "Stock" end
		if fitted == exhaust then return end
		exhaust = fitted
		for _, sound in layers do
			sound.SoundGroup, sound.RollOffMinDistance = Group(fitted), NEAR[fitted]
		end
	end


	local function Gather(s: CarSense.Seen)
		if s.Bike then return end
		plan = plan or CarEngineSound.Engines[s.Character.Sound]
		if not plan then return end
		local loaded = 0
		for i, layer in plan.Layers do
			if not layers[i] and (s.Full or i == plan.Far) then
				layers[i] = Make(layer.Id, true)
				exhaust = ""
			end
			if layers[i] and layers[i].IsLoaded then loaded += 1 end
		end
		local far = layers[plan.Far]
		ready = far ~= nil and far.IsLoaded
		if ready and not loop:GetAttribute("Mixed") then loop:SetAttribute("Mixed", true) end
		full = s.Full and loaded == #plan.Layers
		Pipe()
	end

	local function Turbo(s: CarSense.Seen, dt: number, passing: number)
		if not s.Full or not car:GetAttribute("Turbo") then
			if extras.Spool then Set(extras.Spool, 0) end
			return
		end
		local pulling = s.Load > 0.5 and s.Revs > 0.3
		if not pulling and boost > BLOWS_AT then
			local blow = Extra(BLOW_OFF, "BlowOff", false)
			blow.Volume, blow.PlaybackSpeed, blow.TimePosition = BLOW_OFF.Volume * boost, (0.95 + math.random() * 0.12) * passing, 0
			blow:Play()
			boost = 0
		end
		boost += ((if pulling then s.Revs else 0) - boost) * math.min(dt * (if pulling then BOOST_UP else BOOST_DOWN), 1)
		Set(Extra(SPOOL, "Spool", true), SPOOL.Volume * boost * boost * alive, (0.7 + boost * 0.7) * passing)
	end

	local function Engine(s: CarSense.Seen?, dt: number)
		alive = math.clamp(alive + dt * (if running then 1 / FADE_IN else -1 / FADE_OUT), 0, 1)
		local passing = Doppler.Step(bend, chassis, dt)
		if plan and s then
			mixed = math.clamp(mixed + dt * (if ready then MIX_IN else -MIX_IN), 0, 1)
			CarEngineSound.Mix(plan, s.Revs, s.Load, full, volumes, pitches)
			if s.ShiftedAt ~= shiftedAt then
				shiftedAt = s.ShiftedAt

				local pulling = s.Pedal == "Gas"
				if os.clock() - shiftedAt < 0.4 and alive > 0.5 then
					if pulling then
						dip = 1
						if s.Full and s.UpShift then CarExhaust.Change(car, chassis, lastRevs) end
					end
					if s.Mine then
						local click = Extra(SHIFT, "Shift", false)
						click.Volume, click.TimePosition = SHIFT.Volume * (if pulling then 1 else 0.6), 0
						click:Play()
						if pulling then CarRumble.Tick() end
					end
				end
			end
			lastRevs = s.Revs
			dip = math.max(dip - dt / (s.Character.Shift + CHANGE_MORE), 0)
			if s.Missing then dip = 1 end
			local by, note = alive * mixed * (1 - CHANGE_DIP * dip) * (SHARE[exhaust] or 1), NOTE[exhaust] or 1
			local drift, swell = Wander(seed, s.Revs)
			by, note = by * swell, note * drift * passing
			local share = math.min(dt * FOLLOW, 1)
			for i, sound in layers do
				local want = volumes[i] * by
				local now = sound.Volume + (want - sound.Volume) * share
				Set(sound, if want < 0.004 and now < 0.02 then 0 else now, pitches[i] * note)
			end
			Turbo(s, dt, passing)
		end

		local left = loopVolume * alive * (1 - mixed)
		local pitch = loopSpeed
		if left > 0.004 then

			local along = math.abs(chassis.AssemblyLinearVelocity:Dot(chassis.CFrame.LookVector))
			local pace = math.max(along, engine:GetAttribute(Constants.ENGINE_SPEED_ATTRIBUTE) or 0) / factor
			local drift, swell = Wander(seed, pace / 2)
			pitch = (pitch + pace) * drift * passing
			left *= swell
		end
		Set(loop, left, if left > 0.004 then pitch else nil)
	end

	local function Follow(dt: number)
		since += dt
		judged += dt
		if not close and since < FAR_EVERY then return end
		local passed = math.min(since, 0.2)
		since = 0
		local s = CarSense.Read(car)
		Engine(s, passed)


		local length, whole = getSuspensionLength(), chassis.AssemblyLinearVelocity.Magnitude
		lengths += math.abs(length - lastLength)
		speeds += math.abs(whole - lastSpeed)
		lastLength, lastSpeed = length, whole
		if judged < KNOCK_EVERY then return end
		if lengths / judged > SPRING_FROM then
			playRandomPlayer(springs, lengths / judged * SPRING_VOLUME)
			if s and s.Mine then CarRumble.Bump(lengths / judged / 60) end
		end
		if speeds / judged > CRASH_FROM then playRandomPlayer(crashes, speeds / judged * CRASH_VOLUME) end
		judged, lengths, speeds = 0, 0, 0
	end

	local function Quiet()
		for _, sound in layers do Set(sound, 0) end
		for _, sound in extras do if sound.Looped then Set(sound, 0) end end
		alive, boost, dip = 0, 0, 0
		if loop.Playing then loop:Stop() end
		loop.Volume = loopVolume
	end

	local function Look()
		local away = (chassis.Position - workspace.CurrentCamera.CFrame.Position).Magnitude
		close = away < CLOSE
		local wanted = away < HEAR and (running or alive > 0 or chassis.AssemblyLinearVelocity.Magnitude > 3)
		if wanted then
			CarSense.Ranked()
			local s = CarSense.Read(car)
			if s then Gather(s) end
		end
		if wanted and not step then
			lastLength, lastSpeed = getSuspensionLength(), chassis.AssemblyLinearVelocity.Magnitude
			judged, lengths, speeds = 0, 0, 0
			step = RunService.Heartbeat:Connect(Follow)
		elseif step and not wanted then
			step:Disconnect()
			step = nil
			Quiet()
		end
	end

	local Audio = {}


	function Audio.startNitro() end
	function Audio.stopNitro() end

	function Audio.startupEngine()
		if running then return end
		running = true
		startup:Play()
		loop.Volume = 0
		Look()
	end

	function Audio.shutdownEngine()
		if not running then return end
		running = false
		shutdown:Play()
	end

	task.spawn(function()
		while chassis:IsDescendantOf(workspace) do
			Look()
			task.wait(LOOK_EVERY)
		end
		if step then step:Disconnect() end
	end)

	return Audio
end
