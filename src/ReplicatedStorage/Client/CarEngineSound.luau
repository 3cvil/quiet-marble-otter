





local CarEngineSound = {}

export type Layer = { Id: number, Revs: number, Loud: number, On: boolean?, Off: boolean? }
export type Engine = { Idle: number, Red: number, Far: number, Level: number, Layers: { Layer } }

CarEngineSound.Engines = {
	Four = { Idle = 900, Red = 7300, Far = 3, Level = 0.9, Layers = {
		{ Id = 72045247983478, Revs = 900, Loud = 0.016, On = true, Off = true },
		{ Id = 87020554205567, Revs = 2000, Loud = 0.025, On = true },
		{ Id = 137720399879173, Revs = 4000, Loud = 0.109, On = true },
		{ Id = 78309696508883, Revs = 7000, Loud = 0.15, On = true },
		{ Id = 93246772541231, Revs = 2000, Loud = 0.02, Off = true },
		{ Id = 131730543736213, Revs = 4000, Loud = 0.056, Off = true },
		{ Id = 99140231895078, Revs = 5000, Loud = 0.072, Off = true },
	} },
	Six = { Idle = 850, Red = 6900, Far = 2, Level = 1, Layers = {
		{ Id = 108017704727013, Revs = 1400, Loud = 0.047, On = true, Off = true },
		{ Id = 95788548215805, Revs = 3900, Loud = 0.083, On = true },
		{ Id = 131217311127199, Revs = 6100, Loud = 0.103, On = true },
		{ Id = 108268307661179, Revs = 2000, Loud = 0.011, Off = true },
		{ Id = 82205051630418, Revs = 4700, Loud = 0.045, Off = true },
	} },
	V8 = { Idle = 750, Red = 6300, Far = 4, Level = 1.15, Layers = {
		{ Id = 114429516081468, Revs = 750, Loud = 0.077, On = true, Off = true },
		{ Id = 103692188597008, Revs = 1422, Loud = 0.085, On = true },
		{ Id = 71409334425969, Revs = 2611, Loud = 0.088, On = true },
		{ Id = 100659229161899, Revs = 4201, Loud = 0.214, On = true },
		{ Id = 134186940990232, Revs = 5800, Loud = 0.226, On = true },
		{ Id = 100663488540961, Revs = 1600, Loud = 0.108, Off = true },
		{ Id = 95267699040621, Revs = 3020, Loud = 0.084, Off = true },
		{ Id = 97780266270551, Revs = 4604, Loud = 0.12, Off = true },
	} },

	Exotic = { Idle = 1000, Red = 8400, Far = 4, Level = 1.15, Layers = {
		{ Id = 77409770132809, Revs = 900, Loud = 0.015, On = true, Off = true },
		{ Id = 118878815438630, Revs = 1400, Loud = 0.355, On = true },
		{ Id = 129391248870377, Revs = 3500, Loud = 0.252, On = true },
		{ Id = 100930210504030, Revs = 5500, Loud = 0.227, On = true },
		{ Id = 138943805153884, Revs = 7400, Loud = 0.328, On = true },
		{ Id = 113341053460331, Revs = 8300, Loud = 0.203, On = true },
		{ Id = 72588828653152, Revs = 2500, Loud = 0.295, Off = true },
		{ Id = 113887008185206, Revs = 4550, Loud = 0.192, Off = true },
		{ Id = 109952309367299, Revs = 6450, Loud = 0.239, Off = true },
		{ Id = 73202982385761, Revs = 8100, Loud = 0.292, Off = true },
	} },
	Diesel = { Idle = 750, Red = 4200, Far = 3, Level = 1, Layers = {
		{ Id = 100577176541951, Revs = 800, Loud = 0.059, On = true, Off = true },
		{ Id = 95808388291675, Revs = 1500, Loud = 0.125, On = true, Off = true },
		{ Id = 85995377491583, Revs = 2600, Loud = 0.14, On = true, Off = true },
		{ Id = 70595102499548, Revs = 4100, Loud = 0.225, On = true, Off = true },
	} },
	Electric = { Idle = 1500, Red = 9000, Far = 1, Level = 0.55, Layers = {
		{ Id = 9070018398, Revs = 6000, Loud = 0.21, On = true, Off = true },
	} },
} :: { [string]: Engine }



local PITCH_LOW, PITCH_HIGH = 0.3, 2.2

function CarEngineSound.PerMinute(engine: Engine, revs: number): number
	if not (revs > 0) then return engine.Idle end
	return engine.Idle + (engine.Red - engine.Idle) * math.min(revs, 1.05)
end


function CarEngineSound.Level(engine: Engine, revs: number, load: number): number
	revs, load = math.clamp(revs, 0, 1), math.clamp(load, 0, 1)
	return engine.Level * (0.034 + 0.03 * revs + load * (0.03 + 0.036 * revs))
end

local function Side(layers: { Layer }, side: string, minute: number, share: number, out: { number })
	local under, over: number?
	for i, layer in layers do
		if not (layer :: any)[side] then continue end
		if layer.Revs <= minute then
			if not under or layer.Revs > layers[under :: number].Revs then under = i end
		elseif not over or layer.Revs < layers[over :: number].Revs then
			over = i
		end
	end
	if under and over then

		local along = math.log(minute / layers[under].Revs) / math.log(layers[over].Revs / layers[under].Revs)
		along = math.clamp((along - 0.5) * 1.5 + 0.5, 0, 1)
		out[under] += share * math.cos(along * math.pi / 2) ^ 2
		out[over] += share * math.sin(along * math.pi / 2) ^ 2
	else
		out[(under or over) :: number] += share
	end
end


function CarEngineSound.Mix(engine: Engine, revs: number, load: number, full: boolean, volumes: { number }, pitches: { number })
	if revs ~= revs then revs = 0 end
	if load ~= load then load = 0 end
	local minute, pull = CarEngineSound.PerMinute(engine, revs), math.clamp(load, 0, 1)
	for i in engine.Layers do volumes[i] = 0 end
	if full then
		Side(engine.Layers, "On", minute, pull, volumes)
		Side(engine.Layers, "Off", minute, 1 - pull, volumes)
	else
		volumes[engine.Far] = 1
	end
	local level = CarEngineSound.Level(engine, revs, pull)
	for i, layer in engine.Layers do
		volumes[i] = math.min(math.sqrt(volumes[i]) * level / layer.Loud, 8)
		pitches[i] = math.clamp(minute / layer.Revs, PITCH_LOW, PITCH_HIGH)
	end
end

return CarEngineSound
