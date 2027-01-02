

local Waveform = {}

local RATE = 16000
local BLAST = 0.5
local STARTS, WITHIN = 0.1, 0.003
local BEFORE = 0.0005
local PATIENCE = 10


function Waveform.Read(player: AudioPlayer, from: number, to: number): (number?, number?)
	local giveUp = os.clock() + PATIENCE
	while not player.IsReady do
		if os.clock() > giveUp then return nil end
		task.wait(0.1)
	end
	local ok, wave = pcall(function()
		return player:GetWaveformAsync(NumberRange.new(from, to), math.floor((to - from) * RATE))
	end)
	if not ok then return nil end
	local peak = 0
	for _, level in wave do peak = math.max(peak, math.abs(level)) end
	if peak == 0 then return nil end
	local blast = 1
	while math.abs(wave[blast]) < peak * BLAST do blast += 1 end
	local first = math.max(blast - math.floor(WITHIN * RATE), 1)
	while math.abs(wave[first]) < peak * STARTS do first += 1 end
	return math.max(from + (first - 1) / RATE - BEFORE, from), peak
end

return Waveform
