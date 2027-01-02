--!strict


local First = require(script.Parent.Plan)
local Ramp = First.Ramp
local V = Vector3.new

local Film = {}





export type Shot = { From: number, To: number, On: string, Eye: { Vector3 }, Look: { Vector3 }, Fov: { number }, Follow: boolean?, Own: boolean?, Under: boolean?, Through: boolean? }

local MIDDLE = V(0, 0.6, 0)
local Heaven: { Shot } = {
	{ From = -4, To = 0.2, On = "Home", Own = true, Follow = true, Eye = { V(0, 2.4, 9), V(0, 2.4, 9) }, Look = { V(0, 1, 0), V(0, 1, 0) }, Fov = { 70, 60 } },
	{ From = 0.2, To = 2.2, On = "Home", Follow = true, Eye = { V(-5, -1, -8), V(-4, -0.6, -6.2) }, Look = { V(0, 1, 0), V(0, 1.2, 0) }, Fov = { 52, 47 } },
	{ From = 2.2, To = 5, On = "Spot", Follow = true, Eye = { V(9, 1.4, -13), V(7, 1, -10.5) }, Look = { V(0, 2, 0), V(0, 1, 0) }, Fov = { 62, 58 } },
	{ From = 5, To = 8, On = "Body", Follow = true, Eye = { V(13, -4, -9), V(1, -1, -15) }, Look = { MIDDLE, V(0, 1, 0) }, Fov = { 56, 52 } },
	{ From = 8, To = 11.9, On = "Body", Follow = true, Eye = { V(-14, 2, -30), V(4, 6, -36) }, Look = { V(0, 2, 0), V(0, 3, 0) }, Fov = { 60, 56 } },
	{ From = 11.9, To = 13.5, On = "Body", Follow = true, Eye = { V(0.6, 3.4, -10), V(0.4, 3, -8) }, Look = { V(0, 2.6, 0), V(0, 2.6, 0) }, Fov = { 44, 40 } },
	{ From = 13.5, To = 16.7, On = "Body", Follow = true, Eye = { V(4, 17, 9), V(3, 14, 7) }, Look = { V(0, -10, -3), V(0, -14, -3) }, Fov = { 64, 68 } },
	{ From = 16.7, To = 19.2, On = "Spot", Eye = { V(-60, 8, -66), V(-54, 10, -60) }, Look = { V(0, 34, 0), V(0, 42, 0) }, Fov = { 74, 74 } },
	{ From = 19.2, To = 21.6, On = "Body", Follow = true, Eye = { V(4, 20, -44), V(-2, 14, -40) }, Look = { V(0, -4, 0), V(0, 0, 0) }, Fov = { 62, 58 } },
	{ From = 21.6, To = 24.5, On = "Body", Follow = true, Eye = { V(-26, -16, -42), V(-6, -22, -46) }, Look = { V(0, 2, 0), V(0, 2, 0) }, Fov = { 60, 56 } },
	{ From = 24.5, To = 25.9, On = "Body", Follow = true, Eye = { V(-16, 8, -28), V(-14, 7, -25) }, Look = { MIDDLE, MIDDLE }, Fov = { 50, 44 } },
	{ From = 25.9, To = 27.5, On = "Spot", Follow = true, Through = true, Eye = { V(-26, 104, -40), V(-26, 74, -38) }, Look = { MIDDLE, MIDDLE }, Fov = { 60, 66 } },
	{ From = 27.5, To = 32, On = "Spot", Eye = { V(-60, 30, -70), V(-74, 40, -86) }, Look = { V(0, 6, 0), V(0, 3, 0) }, Fov = { 60, 60 } },
}
local Zeus: { Shot } = {
	{ From = 0, To = 2.3, On = "Home", Own = true, Follow = true, Eye = { V(1.4, 2, 9), V(1.4, 2, 9) }, Look = { V(0, 0.8, 0), V(0, 0.8, 0) }, Fov = { 70, 60 } },
	{ From = 2.3, To = 3.2, On = "Home", Follow = true, Eye = { V(-4.6, -1.8, -6.6), V(-4, -2, -5.8) }, Look = { V(0, 0, 0), V(0, 0.2, 0) }, Fov = { 52, 50 } },
	{ From = 3.2, To = 4.3, On = "Spot", Eye = { V(4.4, 1, 10), V(3.8, 0.8, 9) }, Look = { V(0, 9, 0), V(0, 11, 0) }, Fov = { 82, 84 } },
	{ From = 4.3, To = 5.3, On = "Body", Eye = { V(-1.7, -2.3, -3.5), V(-1.5, -2.4, -3.1) }, Look = { V(0.4, 6.6, 0.8), V(0.5, 6.8, 1) }, Fov = { 86, 84 } },
	{ From = 5.3, To = 5.98, On = "Spot", Follow = true, Eye = { V(0.5, 5, -8.4), V(0.4, 5, -7) }, Look = { V(0, 1.3, 0), V(0, 1.3, 0) }, Fov = { 42, 39 } },
	{ From = 5.98, To = 7.2, On = "Spot", Eye = { V(-24, 3, -30), V(-26, 3.6, -32) }, Look = { V(0, 15, 0), V(0, 13, 0) }, Fov = { 76, 72 } },
	{ From = 7.2, To = 8.8, On = "Spot", Follow = true, Eye = { V(4.8, 3, -9), V(3.4, 4, -6.8) }, Look = { V(0, 0.4, 0), V(0, 0.9, 0) }, Fov = { 48, 44 } },
	{ From = 8.8, To = 13, On = "Spot", Eye = { V(-5, 3.4, -9.4), V(-9, 7, -17) }, Look = { V(0, 3, 0), V(0, 1.6, 0) }, Fov = { 50, 52 } },
}
local Deep: { Shot } = {
	{ From = 0, To = 2.5, On = "Home", Own = true, Follow = true, Eye = { V(-1.2, 2, 9), V(-1.2, 2, 9) }, Look = { V(0, 0.4, 0), V(0, 0.4, 0) }, Fov = { 70, 60 } },
	{ From = 2.5, To = 3.6, On = "Home", Follow = true, Eye = { V(-3, -0.9, -6.4), V(-2.6, -1.2, -5.8) }, Look = { V(0, -1.7, 0), V(0, -1.7, 0) }, Fov = { 52, 48 } },
	{ From = 3.6, To = 5.6, On = "Spot", Follow = true, Eye = { V(-7, 2.4, -12), V(-5.6, 2.8, -10) }, Look = { V(0, 0.8, 0), V(0, 1, 0) }, Fov = { 54, 50 } },
	{ From = 5.6, To = 8.2, On = "Spot", Eye = { V(-4.5, 2.4, -19), V(-3.6, 2, -16) }, Look = { V(1, 6, 0), V(1.4, 8.5, 0) }, Fov = { 62, 60 } },
	{ From = 8.2, To = 9.7, On = "Spot", Eye = { V(-24, 11, -24), V(-20, 8, -21) }, Look = { V(0, 4, 2), V(0, 2, 2) }, Fov = { 58, 54 } },
	{ From = 9.7, To = 10.9, On = "Body", Follow = true, Under = true, Through = true, Eye = { V(-8, 6, -19), V(-6, -5, -18) }, Look = { MIDDLE, MIDDLE }, Fov = { 62, 70 } },
	{ From = 10.9, To = 13.4, On = "Water", Eye = { V(-50, 5, -62), V(-44, 7, -56) }, Look = { V(0, 26, 0), V(0, 40, 0) }, Fov = { 80, 78 } },
	{ From = 13.4, To = 15.4, On = "Water", Follow = true, Eye = { V(26, 18, -46), V(24, 13, -42) }, Look = { V(0, 4, 0), V(0, 4, 0) }, Fov = { 62, 58 } },
	{ From = 15.4, To = 17, On = "Water", Follow = true, Eye = { V(8, 8, -40), V(4, 7, -36) }, Look = { V(0, 2, 0), V(0, 2, 0) }, Fov = { 66, 60 } },
	{ From = 17, To = 18.6, On = "Water", Follow = true, Eye = { V(20, 50, -38), V(16, 36, -36) }, Look = { V(0, 0, 0), V(0, 0, 0) }, Fov = { 58, 62 } },
	{ From = 18.6, To = 21.3, On = "Body", Follow = true, Under = true, Through = true, Eye = { V(4, 4, -17), V(2, 1.6, -13) }, Look = { V(0, 1, 0), V(0, 1.2, 0) }, Fov = { 56, 48 } },
	{ From = 21.3, To = 23.5, On = "Water", Follow = true, Eye = { V(11, 7, -24), V(8, 11, -21) }, Look = { V(0, 1.4, 0), V(0, 1.2, 0) }, Fov = { 54, 48 } },
	{ From = 23.5, To = 27.2, On = "Body", Follow = true, Under = true, Through = true, Eye = { V(3, 12, -15), V(0, 40, -16) }, Look = { MIDDLE, MIDDLE }, Fov = { 56, 62 } },
	{ From = 27.2, To = 31.5, On = "Water", Eye = { V(-34, 24, -44), V(-46, 34, -58) }, Look = { V(0, 0, 0), V(0, 0, 0) }, Fov = { 58, 58 } },
}
Film.Shots = { Heaven = Heaven, Zeus = Zeus, Sea = Deep, Lake = Deep } :: { [string]: { Shot } }


Film.Veils = {
	Heaven = { { 1.75, 2.15, 2.3, 2.9, Color3.fromRGB(255, 244, 214) }, { 26.9, 27.4, 27.6, 28.6, Color3.fromRGB(12, 2, 2) } },
	Zeus = { { 2.95, 3.17, 3.25, 3.6, Color3.fromRGB(26, 30, 38) }, { 10.2, 10.7, 11, 11.9, Color3.fromRGB(4, 5, 8) } },
	Sea = { { 3.25, 3.55, 3.65, 4.1, Color3.fromRGB(70, 96, 98) }, { 25.8, 27, 27.4, 28.4, Color3.fromRGB(0, 5, 8) } },
} :: { [string]: { any } }
Film.Veils.Lake = Film.Veils.Sea
function Film.Veil(kind: string, t: number): (number, Color3)
	for _, veil in Film.Veils[kind] do
		if t > veil[1] and t < veil[4] then return First.Hump(t, veil[1], veil[2], veil[3], veil[4]), veil[5] end
	end
	return 0, Color3.new()
end


function Film.Shot(kind: string, t: number, shift: number): (Shot, number)
	if kind == "Zeus" and shift > 0 and t < 8.8 then t = math.max(math.min(t, 5.3), t - shift) end
	local shots = Film.Shots[kind]
	for i = #shots, 1, -1 do
		if t >= shots[i].From then return shots[i], t end
	end
	return shots[1], t
end

export type Places = { Own: CFrame, Fov: number, Home: CFrame, Spot: CFrame, Water: CFrame, Body: CFrame }


function Film.At(kind: string, t: number, shift: number, at: Places): (CFrame, number, boolean, boolean)
	local shot, now = Film.Shot(kind, t, shift)
	local x = math.clamp((now - shot.From) / (shot.To - shot.From), 0, 1)
	local base: CFrame
	if shot.On == "Home" then base = at.Home elseif shot.On == "Water" then base = at.Water elseif shot.On == "Body" then
		base = (if kind == "Sea" or kind == "Lake" then at.Water else at.Spot).Rotation + at.Body.Position
	else base = at.Spot end
	local eye = base * shot.Eye[1]:Lerp(shot.Eye[2], x)
	local look = shot.Look[1]:Lerp(shot.Look[2], x)
	local target = if shot.Follow then base.Rotation * look + at.Body.Position else base * look
	if not shot.Under and shot.On == "Water" then target = Vector3.new(target.X, math.max(target.Y, at.Water.Y + 1.5), target.Z) end
	local view = CFrame.lookAt(eye, target)
	local fov = shot.Fov[1] + (shot.Fov[2] - shot.Fov[1]) * x
	if shot.Own then
		local ease = Ramp(x, 0.06, 1)
		view, fov = at.Own:Lerp(view, ease), at.Fov + (fov - at.Fov) * ease
	end
	return view, fov, shot.Under == true, shot.Through == true
end



local FAR, WIDE, SIDES = 20, { -9, -4.5, 0, 4.5, 9 }, { 0, 1, -1, 2, -2, 3, -3, 4 }
function Film.Open(shot: Shot, spot: CFrame, params: RaycastParams): CFrame
	if shot.On ~= "Spot" or (shot.Eye[1] * V(1, 0, 1)).Magnitude < FAR then return spot end
	local best, most = spot, -1
	for _, side in SIDES do
		local turned, open = spot * CFrame.Angles(0, side * math.pi / 4, 0), 0
		local middle = turned * V(0, 4, 0)
		for _, eye in shot.Eye do
			local across = turned.Rotation * V(eye.X, 0, eye.Z).Unit:Cross(Vector3.yAxis)
			for _, off in WIDE do
				local way = turned * eye + across * off - middle
				local hit = workspace:Raycast(middle, way, params)
				open += (if hit then (hit.Position - middle).Magnitude / way.Magnitude else 1) * (if off == 0 then 3 else 1)
			end
		end
		if open > most + 0.2 then best, most = turned, open end
	end
	return best
end


function Film.Clear(view: CFrame, body: Vector3, params: RaycastParams): CFrame
	local way = view.Position - body
	local hit = if way.Magnitude > 1 then workspace:Raycast(body, way, params) else nil
	if not hit then return view end
	local near = body + way.Unit * math.max((hit.Position - body).Magnitude - 1.2, 1.5)
	return view.Rotation + near
end

return Film
