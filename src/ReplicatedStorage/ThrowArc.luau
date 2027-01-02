



local ThrowArc = {}

ThrowArc.SPEED = 75
ThrowArc.LIFT = 14
ThrowArc.CARRY = 0.5
ThrowArc.MAX_CARRY = 45


ThrowArc.Kinds = {
	Frag = { Fuse = 2.5, Radius = 24, MaxDamage = 230, MinDamage = 45 },

	Flash = { Fuse = 1.6, Range = 45, MinBlind = 2 / 3, MaxBlind = 3 },
	Fire = {
		Fuse = 5, Duration = 14, Tick = 0.5, TickDamage = 4,
		BurnOn = 6,
		Pool = 8,
		Reach = 20,
		Creep = 3,
		Start = 0.55,
	},
}


function ThrowArc.Launch(head: Vector3, aim: Vector3, moving: Vector3): (Vector3, Vector3)
	local direction = aim.Unit
	moving *= math.min(1, ThrowArc.MAX_CARRY / math.max(moving.Magnitude, 1))
	local origin = head + direction * 2.2 + Vector3.yAxis * 0.2
	return origin, direction * ThrowArc.SPEED + Vector3.yAxis * ThrowArc.LIFT + moving * ThrowArc.CARRY
end


function ThrowArc.Path(origin: Vector3, velocity: Vector3, params: RaycastParams, seconds: number?): ({ Vector3 }, RaycastResult?, number)
	local gravity = Vector3.new(0, -workspace.Gravity, 0)
	local points = { origin }
	local position = origin
	local step = 1 / 15
	local count = math.round((seconds or 2.5) / step)
	for i = 1, count do
		local nextVelocity = velocity + gravity * step
		local move = (velocity + nextVelocity) * 0.5 * step
		local result = workspace:Raycast(position, move, params)
		if result then
			table.insert(points, result.Position)
			return points, result, (i - 1 + result.Distance / move.Magnitude) * step
		end
		position, velocity = position + move, nextVelocity
		table.insert(points, position)
	end
	return points, nil, count * step
end



function ThrowArc.FireRadius(patch: { Radius: number, Delay: number, Wall: boolean? }, age: number): number
	if patch.Wall then return patch.Radius end
	local fire = ThrowArc.Kinds.Fire
	local spread = math.clamp((age - patch.Delay) / (fire.Creep - patch.Delay), 0, 1)
	return patch.Radius * (fire.Start + (1 - fire.Start) * spread)
end


function ThrowArc.Stats(kind: string): { { Label: string, Value: string } }
	local kinds = ThrowArc.Kinds
	if kind == "Frag" then
		return {
			{ Label = "Damage", Value = string.format("%g", kinds.Frag.MaxDamage) },
			{ Label = "Blast radius", Value = string.format("%g studs", kinds.Frag.Radius) },
			{ Label = "Fuse", Value = string.format("%g s", kinds.Frag.Fuse) },
		}
	elseif kind == "Flash" then
		return {
			{ Label = "Blinds", Value = string.format("up to %g s", kinds.Flash.MaxBlind) },
			{ Label = "Range", Value = string.format("%g studs", kinds.Flash.Range) },
			{ Label = "Fuse", Value = string.format("%g s", kinds.Flash.Fuse) },
		}
	elseif kind == "Fire" then
		return {
			{ Label = "Burns", Value = string.format("%g s", kinds.Fire.Duration) },
			{ Label = "Fire damage", Value = string.format("%g/s", kinds.Fire.TickDamage / kinds.Fire.Tick) },
			{ Label = "Spread", Value = string.format("%g studs", kinds.Fire.Reach) },
		}
	end
	return {}
end

return ThrowArc
