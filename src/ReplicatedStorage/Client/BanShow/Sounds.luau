--!strict


local SoundService = game:GetService("SoundService")

local Plan = require(script.Parent.Plan)

local Sounds = {}
Sounds.__index = Sounds

local At = Plan.At
export type Cue = { Id: number, At: number, To: number, Volume: number, In: number, Out: number, Speed: number?, Near: (boolean | string)?, Skip: number? }


local CUES: { Cue } = {
	{ Id = 9112775629, At = -3.6, To = 3, Volume = 2.2, In = 2.5, Out = 2 },
	{ Id = 9114792221, At = 1.6, To = At.Die, Volume = 1.3, In = 3, Out = 0.12 },
	{ Id = 9114792002, At = 5.5, To = At.Die, Volume = 1.3, In = 3.5, Out = 0.12, Speed = 1.06 },

	{ Id = 9114792221, At = At.Die + 0.9, To = At.Shut, Volume = 0.9, In = 2, Out = 1, Speed = 0.42, Skip = 4 },
	{ Id = 9120016488, At = Plan.Bolts[1], To = Plan.Bolts[1] + 8, Volume = 1.6, In = 0, Out = 2, Skip = 0.4 },
	{ Id = 9112775181, At = At.Quake - 0.4, To = At.Boom + 0.6, Volume = 1.1, In = 1, Out = 1.2 },
	{ Id = 9113219397, At = At.Quake, To = At.Quake + 4, Volume = 3, In = 0, Out = 1, Near = true, Skip = 0.4 },
	{ Id = 9118584958, At = At.Open, To = At.Open + 3.5, Volume = 3, In = 0, Out = 1, Near = true, Skip = 0.5 },
	{ Id = 9113222895, At = At.Open + 0.2, To = At.Edge + 1, Volume = 3, In = 0.3, Out = 1.5, Near = true },
	{ Id = 9114628620, At = At.Rise + 0.4, To = At.Rise + 4.5, Volume = 2, In = 0.1, Out = 1, Speed = 0.5 },
	{ Id = 9125484526, At = At.Edge - 0.05, To = At.Edge + 4, Volume = 1, In = 0, Out = 1, Skip = 0.08 },
	{ Id = 9120017047, At = Plan.Tugs[1], To = Plan.Tugs[1] + 6, Volume = 2, In = 0, Out = 2, Skip = 0.3 },
	{ Id = 9125484511, At = Plan.Tugs[1], To = Plan.Tugs[1] + 3, Volume = 0.8, In = 0, Out = 1, Speed = 1.1, Skip = 0.2 },
	{ Id = 9125484367, At = Plan.Tugs[2], To = Plan.Tugs[2] + 3, Volume = 1, In = 0, Out = 1, Skip = 0.08 },
	{ Id = 9125484511, At = Plan.Tugs[3], To = Plan.Tugs[3] + 3, Volume = 1, In = 0, Out = 1, Speed = 0.92, Skip = 0.2 },
	{ Id = 5135048853, At = At.Grab - 0.3, To = At.Slam + 1, Volume = 0.55, In = 0, Out = 1, Speed = 0.62 },

	{ Id = 1842312951, At = At.Red, To = At.Red + 7, Volume = 1.6, In = 0, Out = 3, Speed = 0.42 },
	{ Id = 1842312951, At = At.Grab - 1.7, To = At.Grab + 3, Volume = 1.6, In = 0, Out = 1.5, Speed = 0.38 },
	{ Id = 1842312951, At = At.Shut, To = Plan.Length, Volume = 1.8, In = 0, Out = 1.5, Speed = 0.36 },
	{ Id = 9039692201, At = At.Edge - 0.05, To = At.Edge + 6, Volume = 1.1, In = 0, Out = 2.5 },
	{ Id = 9039692201, At = At.Rip, To = At.Slam + 1.6, Volume = 1.2, In = 0, Out = 1, Speed = 0.8 },
	{ Id = 9113926535, At = At.Edge + 0.7, To = At.Edge + 4, Volume = 2.2, In = 0.2, Out = 0.8, Near = true, Speed = 0.7 },
	{ Id = 9125889942, At = At.Rise + 0.9, To = At.Rise + 6, Volume = 2.2, In = 0.1, Out = 1, Near = true, Speed = 0.6 },
	{ Id = 9125889406, At = At.Grab - 1.3, To = At.Grab + 1.6, Volume = 2.4, In = 0, Out = 0.6, Near = true, Speed = 0.55 },

	{ Id = 9113542363, At = At.Grab - 0.22, To = At.Grab + 0.6, Volume = 2.4, In = 0, Out = 0.2, Near = true, Speed = 0.6 },
	{ Id = 9113542386, At = At.Grab - 0.1, To = At.Grab + 1.2, Volume = 2.6, In = 0, Out = 0.3, Near = true, Speed = 0.55 },
	{ Id = 9113539663, At = At.Grab + 0.02, To = At.Grab + 1.6, Volume = 2.8, In = 0, Out = 0.3, Near = true, Speed = 0.5 },
	{ Id = 9113538757, At = At.Grab + 0.4, To = At.Rip + 0.6, Volume = 2.6, In = 0, Out = 0.4, Near = true, Speed = 0.6 },
	{ Id = 9118649657, At = At.Grab + 0.15, To = At.Rip + 0.4, Volume = 2.4, In = 0.1, Out = 0.4, Near = true, Speed = 0.6 },
	{ Id = 9114628818, At = At.Rip, To = At.Slam + 2, Volume = 2, In = 0, Out = 1, Speed = 0.45 },
	{ Id = 9113551995, At = At.Slam - 0.05, To = At.Slam + 3, Volume = 1.6, In = 0, Out = 1, Skip = 1.08 },
	{ Id = 9113807250, At = At.Shut - 0.6, To = At.Boom, Volume = 3, In = 0.3, Out = 0.08, Near = true, Skip = 9 },
	{ Id = 9114222256, At = At.Boom - 0.05, To = Plan.Length, Volume = 1.8, In = 0, Out = 1.5, Skip = 2.9 },
}
Sounds.Cues = CUES


function Sounds.Level(cue: Cue, t: number): number
	if t < cue.At or t >= cue.To then return 0 end
	local rise = if cue.In > 0 then math.min((t - cue.At) / cue.In, 1) else 1
	return rise * math.min((cue.To - t) / cue.Out, 1)
end


function Sounds.new(cues: { Cue }, anchor: Instance, group: SoundGroup, other: Instance?)
	local self = setmetatable({ Cues = cues, Playing = {} :: { [number]: Sound } }, Sounds)
	self.Folder = Instance.new("Folder")
	self.Folder.Name = "BanShowSounds"
	self.Folder.Parent = SoundService
	for i, cue in cues do
		local sound = Instance.new("Sound")
		sound.SoundId = "rbxassetid://" .. cue.Id
		sound.Volume = 0
		sound.PlaybackSpeed = cue.Speed or 1
		sound.SoundGroup = group
		if cue.Near then
			sound.RollOffMode, sound.RollOffMinDistance, sound.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 90, 1600
		end
		sound.Parent = if cue.Near == "Water" and other then other elseif cue.Near then anchor else self.Folder
		self.Playing[i] = sound
	end
	return self
end

function Sounds.Update(self: any, t: number)
	for i, cue in self.Cues :: { Cue } do
		local sound: Sound = self.Playing[i]
		local level = Sounds.Level(cue, t)
		if level <= 0 then
			if sound.IsPlaying and t >= cue.To then sound:Stop() end
			continue
		end
		sound.Volume = cue.Volume * level
		if not sound.IsPlaying and sound.IsLoaded then
			local late = (t - cue.At) * sound.PlaybackSpeed
			local into = (cue.Skip or 0) + (if late > 0.2 then late else 0)
			if into < sound.TimeLength - 0.1 then
				sound:Play()
				if into > 0 then sound.TimePosition = into end
			end
		end
	end
end

function Sounds.Destroy(self: any)
	for _, sound in self.Playing do sound:Destroy() end
	self.Folder:Destroy()
	table.clear(self.Playing)
end

return Sounds
