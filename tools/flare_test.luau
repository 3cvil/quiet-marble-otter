

local fs = require("./gamefiles")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Vector3 = roblox.Vector3

local function Load(path: string, env)
	return luau.load(fs.readFile(path), { debugName = path, environment = env, injectGlobals = true })()
end
local function Check(ok: any, what: string)
	if not ok then error(what, 2) end
end

local FlareFlight = Load("src/ReplicatedStorage/FlareFlight.luau", { Vector3 = Vector3 })




local function Thing(props)
	return setmetatable(props or {}, { __index = function(self, key)
		if key == "Position" or key == "Enabled" or key == "Parent" then return nil end
		return function() return self end
	end })
end
local EYE = Vector3.new(0, 5, 0)
local launch, draw, after, clock, built
local muzzle
local remote = { OnClientEvent = { Connect = function(_, f) launch = f end } }
local function Start()
	clock, built = 100, nil
	local modules = { FlareFlight = FlareFlight, Effects = { Replaying = function() return false end }, UIStyle = { Touch = function() return false end },
		GunFX = { MuzzleCFrame = function() return muzzle and { Position = muzzle } end, FlareBurst = function() end, Seen = function() end } }
	local remotes = {}
	remotes.WaitForChild = function(self, name) return if name == "FlareFlight" then remote elseif name == "RenderGunEffectRequest" then { OnClientEvent = { Connect = function() end } } else self end
	remotes.Weapons = { Guns = remotes }
	local client = { WaitForChild = function(_, name) return name end }
	local storage = { RemoteEvents = remotes, WaitForChild = function(_, name) return if name == "RemoteEvents" then remotes elseif name == "Client" then client else name end }
	local services = { ReplicatedStorage = storage, TweenService = Thing(), RunService = { BindToRenderStep = function(_, _, priority, f) after, draw = priority, f end } }
	Load("src/StarterPlayerScripts/GunFXWatcher.client.luau", {
		game = { GetService = function(_, name) return services[name] end },
		workspace = { CurrentCamera = { CFrame = { Position = EYE } }, GetServerTimeNow = function() return clock end },
		require = function(name) return modules[name] end,
		typeof = function(v) return if type(v) == "table" and v.Gun then "Instance" else typeof(v) end,
		task = { delay = function() end },
		Instance = { new = function(class)
			local thing = Thing()
			if class == "Part" then built = thing elseif class == "PointLight" or class == "ParticleEmitter" then

				setmetatable(thing, { __newindex = function(self, key, value)
					rawset(self, key, value)
					if key == "Parent" then rawset(value, self.Name, self) end
				end })
			elseif class == "Sound" then thing.Play = function() end end
			return thing
		end },
		Vector3 = Vector3, Color3 = roblox.Color3, ColorSequence = { new = function() end }, NumberSequence = { new = function() end },
		NumberSequenceKeypoint = { new = function() end }, NumberRange = { new = function() end }, Vector2 = roblox.Vector2,
		Enum = setmetatable({ RenderPriority = { Camera = { Value = 200 } } }, { __index = roblox.Enum }),
		TweenInfo = { new = function() end },
	})
end
local GUN = { Gun = true, IsDescendantOf = function() return true end }


local function Fire(from, way, late: number, fps: number, frames: number)
	Start()
	launch("Launch", 1, from, way.Unit * FlareFlight.SPEED, clock - late, GUN)
	local at, truth = {}, {}
	local p, v = from, way.Unit * FlareFlight.SPEED
	local left = late
	while left > 0 do local s = math.min(left, 1 / 60) p, v = FlareFlight.Step(p, v, s) left -= s end
	for i = 1, frames do
		clock += 1 / fps
		draw(1 / fps)
		p, v = FlareFlight.Step(p, v, 1 / fps)
		at[i], truth[i] = built.Position, p
	end
	return at, truth
end

local shots = 0
for _, way in { Vector3.new(0, 0, 1), Vector3.new(0, 1, 0.2), Vector3.new(1, -0.3, 1) } do
	for _, late in { 0, 0.05, 0.15, 0.3 } do
		for _, fps in { 30, 60, 144 } do
			local server, seen = Vector3.new(1, 4, 1), Vector3.new(0.1, 4.8, 2)
			muzzle = seen
			local at, truth = Fire(server, way, late, fps, fps)
			local what = `way {way}, {late} s late, {fps} fps`
			Check((at[1] - seen).Magnitude < 1e-3, `{what}: first drawn {(at[1] - seen).Magnitude} studs from the end of the barrel`)
			for i = 2, #at do
				Check((at[i] - at[i - 1]):Dot(way.Unit) > 0, `{what}: goes backwards at frame {i}`)
				if (i - 1) / fps >= FlareFlight.JOIN then
					Check((at[i] - truth[i]).Magnitude < 1e-2, `{what}: still {(at[i] - truth[i]).Magnitude} studs off the server's flight at frame {i}`)
				end
			end
			shots += 1
		end
	end
end


for _, where in { false, Vector3.new(200, 0, 0) } do
	muzzle = where or nil
	local at, truth = Fire(Vector3.new(1, 4, 1), Vector3.zAxis, 0.1, 60, 5)
	for i = 1, 5 do Check((at[i] - truth[i]).Magnitude < 1e-3, "no barrel to leave: off the server's flight") end
end


muzzle = Vector3.new(0, 4.8, 2)
Fire(Vector3.new(1, 4, 1), Vector3.zAxis, 0.05, 60, 1)
Check(built.Smoke.Enabled == false, "smoke at the eye")
for _ = 1, 10 do clock += 1 / 60 draw(1 / 60) end
Check(built.Smoke.Enabled == true, "no smoke in flight")
launch("Land", 1, Vector3.new(0, 0, 1), false)
Check(built.Smoke.Enabled == true and (built.Position - Vector3.new(0, 0, 1)).Magnitude < 1e-3, "landed wrong")


local gunAt = tonumber(string.match(fs.readFile("src/StarterPlayerScripts/GunPoses.client.luau"), '"GunViewmodel", Enum%.RenderPriority%.Camera%.Value %+ (%d+)'))
Check(gunAt and after > 200 + gunAt, "the flare is placed before the gun it leaves")


muzzle = Vector3.new(1, 4, 1 + 88 * 0.2)
Check((Fire(Vector3.new(1, 4, 1), Vector3.xAxis, 0.1, 60, 1)[1] - muzzle).Magnitude < 1e-3, "left behind by a fast car")




local TOP, BREECH, MOUTH = 0.492, -0.07, 0.675
local WIDE = 0.282
local SIGHT, FRONT = { 0.527, -0.19 }, { 0.527, 0.65 }
local PISTOL, EYE_RELIEF = 0.308 / 1.35, 1.35
local size = Load("src/ReplicatedStorage/Client/PistolSize.luau", {})({ Name = "Flare Gun", GetAttribute = function() return nil end })
local eye = SIGHT[2] - EYE_RELIEF / size
local share = WIDE / (BREECH - eye)
Check(math.abs(share / PISTOL - 1) < 0.02, `aiming, the flare gun is {share / PISTOL} times as wide on screen as the other pistols`)
local function Under(up: number, ahead: number): number return math.deg(math.atan2(SIGHT[1] - up, ahead - eye)) end
Check(math.abs(Under(FRONT[1], FRONT[2])) < 0.1, "the bead isn't level with the eye")
Check(Under(TOP, BREECH) < 2 and Under(TOP, MOUTH) > 0, "you look along the side of the barrel, not over it")

print(("ok: %d flares leave the barrel and join the server's flight"):format(shots))
