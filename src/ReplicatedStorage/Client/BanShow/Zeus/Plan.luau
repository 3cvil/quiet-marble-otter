--!strict


local First = require(script.Parent.Parent.Plan)

local Plan = {}
local Ramp, Hump, Knock = First.Ramp, First.Hump, First.Knock

Plan.Lead = 0
Plan.Length = 13
Plan.Under = 10.7
Plan.MOST = 4
Plan.STAND = 3
Plan.At = { Still = 0.3, Static = 0.9, Wind = 1.6, Lift = 2.6, Veil = 3.2, Eye = 3.7, God = 4.3, Hush = 5.3, Strike = 6, Stand = 7.4, Crumble = 9, Gone = 10.4, Home = 12.3 }
Plan.APART = 0.7
Plan.SKY = 330

local At = Plan.At

function Plan.StrikeAt(index: number): number return At.Strike + (index - 1) * Plan.APART end


function Plan.Strikes(count: number): { { At: number, Strong: number, Index: number } }
	local list = {}
	for i = 1, count do table.insert(list, { At = Plan.StrikeAt(i), Strong = 1, Index = i }) end
	local last = Plan.StrikeAt(count)
	table.insert(list, { At = last + 1.5, Strong = 0.5, Index = 0 })
	if count < 4 then table.insert(list, { At = last + 2.6, Strong = 0.35, Index = 0 }) end
	return list
end


function Plan.Flash(t: number, count: number): number
	local most = 0
	for _, strike in Plan.Strikes(count) do
		local since = t - strike.At
		if since > 0 and since < 1.6 then most = math.max(most, strike.Strong * math.min(since / 0.05, 1) * math.exp(-math.max(since - 0.12, 0) * 3.2)) end
	end
	return most
end


function Plan.Bolt(since: number): (number, number)
	if since <= 0 or since > 0.75 then return 0, 0 end
	return math.min(since / 0.03, 1) * (1 - Ramp(since, 0.3, 0.75)), 1 - 0.75 * Ramp(since, 0.05, 0.6)
end


function Plan.Body(t: number, index: number): (CFrame, number, number, number)
	local hit = t - Plan.StrikeAt(index)
	local float = 0.9 * Ramp(t, At.Lift, At.Hush)
	local y = float + 0.04 * math.sin(t * 2.2)
	local out = 0.42 * Ramp(t, At.Lift, At.Hush)
	local shake, limp, lean = 0, 0, -8 * Ramp(t, At.Lift, At.Hush)
	if hit > 0 then
		local gripped = 1 - Ramp(hit, 0.75, 1.3)
		y = (0.9 + 2.6 * Ramp(hit, 0, 0.12)) * gripped
		out = 0.42 + 0.58 * Ramp(hit, 0, 0.08)
		shake = gripped * Ramp(hit, 0, 0.05)
		lean = -8 - 16 * Ramp(hit, 0, 0.1)
		out *= gripped
		lean *= gripped
		limp = Ramp(hit, 1, 1.6)
		y -= 0.28 * Knock(t, Plan.StrikeAt(index) + 1.3, 0.25)
	end
	local frame = CFrame.new(0, y, 0) * CFrame.new(math.noise(t * 14, index, 2) * 0.35 * shake, 0, math.noise(t * 14, index, 5) * 0.35 * shake)
		* CFrame.Angles(math.rad(lean - 7 * limp), 0, math.rad(5 * math.noise(t * 0.8, index, 7) * limp))
	return frame, out, shake, limp
end


local ORDER = { 1, 0.1, 0.3, 0.62, 0.78, 0.45 }
function Plan.Crumble(t: number, index: number, n: number): number
	local from = At.Crumble + 0.05 * index + ORDER[(n - 1) % 6 + 1] * 0.75
	return math.clamp((t - from) / 0.6, 0, 1)
end


function Plan.Heat(t: number, index: number): number
	local since = t - Plan.StrikeAt(index)
	return if since < 0 then 0 else math.exp(-since * 0.5) * (1 - 0.7 * Ramp(t, At.Crumble, At.Gone))
end
function Plan.Charred(t: number, index: number): boolean return t >= Plan.StrikeAt(index) + 0.06 end


function Plan.Static(t: number): number
	return Ramp(t, At.Static, At.Hush - 0.6) * (1 - Ramp(t, At.Hush, At.Hush + 0.25)) + 0.8 * Hump(t, At.Strike, At.Strike + 0.1, At.Stand, At.Crumble)
end


function Plan.Eye(t: number): (number, number)
	return Hump(t, At.Eye - 0.3, At.Eye + 0.5, At.Crumble + 1.4, At.Home - 0.3), Ramp(t, At.Eye, At.God + 0.2) * (1 - 0.55 * Ramp(t, At.Crumble, At.Home))
end

function Plan.God(t: number): number
	return Hump(t, At.God, At.God + 0.4, At.Hush - 0.15, At.Hush + 0.25) + 0.75 * Hump(t, At.Strike, At.Strike + 0.05, At.Strike + 0.35, At.Strike + 1)
end

function Plan.Shaft(t: number): number return 0.55 * Ramp(t, At.Eye, At.God + 0.3) * (1 - Ramp(t, At.Hush - 0.1, At.Hush + 0.3)) end

function Plan.Quake(t: number, count: number): number
	local shake = 0.18 * Hump(t, At.Wind, At.God, At.Hush, At.Hush + 0.2)
	for _, strike in Plan.Strikes(count) do shake += strike.Strong * Knock(t, strike.At, 0.35) end
	return math.min(shake + 0.15 * Knock(t, At.Crumble + 0.3, 0.3), 1)
end

return Plan
