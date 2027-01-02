--!strict


local HELD_SPEED, STICK_SPEED, SETTLE = 210, 300, 0.12
local STAND = 0.35
local WAYS: { [string]: Vector2 } = { Left = Vector2.new(-1, 0), Right = Vector2.new(1, 0), Up = Vector2.new(0, -1), Down = Vector2.new(0, 1) }


type Uses = { Moved: (Vector2, boolean) -> (), Lifted: () -> () }
export type DragTool = { Spot: Vector2, Down: boolean, Finger: boolean, Take: (GuiObject, Vector2, Uses) -> (), Key: (string) -> (), Step: (number) -> () }


return function(ui: any, desk: GuiObject, size: { number }, lift: number, playing: () -> boolean): DragTool
	local tool: GuiObject, uses: Uses = nil :: any, nil :: any
	local above, slide, idle = Vector2.new(0, if ui.OnTouch then -lift else 0), Vector2.zero, 0
	local drag: DragTool = { Spot = Vector2.zero, Down = false, Finger = false } :: any

	local function Lay(to: Vector2)
		drag.Spot = Vector2.new(math.round(math.clamp(to.X, -size[1] / 2, size[1] / 2)), math.round(math.clamp(to.Y, -size[2] / 2, size[2] / 2)))
		tool.Position = UDim2.new(0.5, drag.Spot.X, 0.5, drag.Spot.Y)
	end
	local function Move(to: Vector2)
		Lay(to)
		local fresh = not drag.Down
		drag.Down = true
		uses.Moved(drag.Spot, fresh)
	end
	local function Lift()
		if not drag.Down then return end
		drag.Down, drag.Finger = false, false
		uses.Lifted()
	end

	function drag.Take(new: GuiObject, from: Vector2, now: Uses)
		tool, uses, drag.Down, drag.Finger, slide = new, now, false, false, Vector2.zero
		Lay(from)
	end
	ui.Drag(desk, function(at: Vector2)
		if not playing() then return end
		Lift()
		drag.Finger = true
		Move(at + above)
	end, function(_, at: Vector2)
		if drag.Finger and playing() then Move(at + above) end
	end, function() if drag.Finger then Lift() end end)

	local function Push(by: Vector2)
		idle = 0
		Move(drag.Spot + by)
	end
	function drag.Key(key: string) if WAYS[key] and not drag.Finger then Push(WAYS[key] * 3) end end
	function drag.Step(dt: number)
		if drag.Finger then return end
		local stick: Vector2 = ui.Stick()
		local by = stick * stick.Magnitude * STICK_SPEED
		for key, since in ui.Held do
			if WAYS[key] and os.clock() - since > SETTLE then by += WAYS[key] * HELD_SPEED end
		end
		slide += by * dt
		idle += dt
		if by.Magnitude > 0 then idle = 0 end
		if slide.Magnitude >= 1 then
			Push(slide)
			slide = Vector2.zero
		elseif idle > STAND then Lift() end
	end
	return drag
end
