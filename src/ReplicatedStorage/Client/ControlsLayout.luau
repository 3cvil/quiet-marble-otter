--!strict

local ControlsLayout = { ROW = 26, HEAD = 60, EDGE = 16, CLOSE = 44 }

local MARGIN, GAP = 12, 10
local LONGEST = 15

export type Page = { Columns: number, Rows: number, Width: number, Height: number, Body: number, Canvas: number }


function ControlsLayout.Of(screen: Vector2, count: number, wide: number): Page
	local round = 2 * ControlsLayout.EDGE
	local room = screen.Y - 2 * MARGIN - ControlsLayout.HEAD - ControlsLayout.EDGE
	local most = math.max(1, (screen.X - 2 * MARGIN - round + GAP) // (wide + GAP))
	local columns = math.clamp(math.ceil(count / math.clamp(room // ControlsLayout.ROW, 1, LONGEST)), 1, most)
	local rows = math.ceil(count / columns)
	local canvas = rows * ControlsLayout.ROW
	local body = math.min(canvas, room)
	return { Columns = columns, Rows = rows, Width = columns * (wide + GAP) - GAP + round, Height = ControlsLayout.HEAD + body + ControlsLayout.EDGE, Body = body, Canvas = canvas }
end


function ControlsLayout.At(page: Page, i: number, wide: number): Vector2
	return Vector2.new((i - 1) // page.Rows * (wide + GAP), (i - 1) % page.Rows * ControlsLayout.ROW)
end

return ControlsLayout
