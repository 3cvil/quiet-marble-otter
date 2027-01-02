



local RiderView = { Off = Vector3.zero, Tip = 0 }

local PULL = 8
local FAR, FAR_FIRST = 1.5, 0.6
local JUMP = 40
local UNDER = 1
local STALE = 0.5
local SANE = 1e5

export type View = { Seat: Instance?, At: Vector3, Speed: Vector3 }

function RiderView.New(): View
	return { Seat = nil, At = Vector3.zero, Speed = Vector3.zero }
end


function RiderView.SeatOf(subject: Instance?, own: Humanoid?): BasePart?
	if not subject or subject ~= own then return nil end
	local seat = (subject :: Humanoid).SeatPart
	return if seat and seat:IsA("Seat") then seat else nil
end


function RiderView.Step(view: View, seat: Instance?, at: Vector3, speed: Vector3, dt: number, first: boolean): Vector3
	if not seat then
		view.Seat = nil
		return at
	end
	if not (at.Magnitude < SANE) then return if view.Seat == seat then view.At else at end
	local ahead = view.At + view.Speed * dt
	local off = at - ahead
	if view.Seat ~= seat or not (dt <= STALE) or not (off.Magnitude < JUMP) then
		view.Seat, view.At, view.Speed = seat, at, if speed.Magnitude < SANE then speed else Vector3.zero
		return at
	end
	if dt <= 0 then return view.At end

	local keep = math.exp(-PULL * dt)
	local new = ahead + off * (1 - keep * keep)
	view.Speed += off * ((1 - keep) * (1 - keep) / dt)
	local gap, most = new - at, if first then FAR_FIRST else FAR
	if gap.Magnitude > most then new = at + gap.Unit * most end
	view.At = new
	return new
end



function RiderView.Round(view: View, look: Vector3, zoom: number): (Vector3, number)
	local flat = Vector3.new(look.X, 0, look.Z)
	if not view.Seat or zoom <= UNDER or flat.Magnitude < 1e-3 then return look, 0 end
	local pitch, most = math.asin(math.clamp(look.Y, -1, 1)), math.asin(UNDER / zoom)
	if not (pitch > most) then return look, 0 end
	return flat.Unit * math.cos(most) + Vector3.yAxis * math.sin(most), pitch - most
end

return RiderView
