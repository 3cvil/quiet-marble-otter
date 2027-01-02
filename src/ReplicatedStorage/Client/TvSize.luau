--!strict










local GuiService = game:GetService("GuiService")

local WINDOW, HUD = 1.4, 1.3
local SAFE = 0.05
local GAP = 12
local MONEY_TOP = -52

local TvSize = {}

local on = false
local function Look(): boolean
	local ok, large = pcall(function() return GuiService.ViewportDisplaySize == Enum.DisplaySize.Large end)
	return ok and large
end
on = Look()

local function View(): Vector2
	return if workspace.CurrentCamera then workspace.CurrentCamera.ViewportSize else Vector2.new(1920, 1080)
end

function TvSize.On(): boolean return on end
function TvSize.Window(): number return if on then WINDOW else 1 end
function TvSize.Hud(): number return if on then HUD else 1 end
function TvSize.Edge(): number return if on then math.max(math.round(View().X * SAFE) - GAP, 0) else 0 end
function TvSize.Down(y: number): number return if on then math.round(MONEY_TOP + (y - MONEY_TOP) * HUD) else y end

function TvSize.Inside(object: Instance?): number
	local scale = 1
	while on and object and object:IsA("GuiBase2d") do
		local own = object:FindFirstChildOfClass("UIScale")
		if own then scale *= own.Scale end
		object = object.Parent
	end
	return scale
end


function TvSize.Fit(size: Vector2, most: number): number
	local room = View() * (1 - 2 * SAFE)
	return math.max(1, math.min(most, room.X / math.max(size.X, 1), room.Y / math.max(size.Y, 1)))
end

local grown: { [GuiObject]: () -> () } = {}
local listeners: { () -> () } = {}

function TvSize.Changed(fn: () -> ())
	table.insert(listeners, fn)
end

function TvSize.Grow(panel: GuiObject, most: (() -> number)?)
	if grown[panel] then return end
	local function Fit()
		local scale = panel:FindFirstChildOfClass("UIScale")
		if not on and not scale then return end
		if scale and scale.Name ~= "TvScale" then return end
		if not scale then
			scale = Instance.new("UIScale")
			scale.Name, scale.Parent = "TvScale", panel
		end
		local now = (scale :: UIScale).Scale
		local size = panel.AbsoluteSize / now
		if panel:IsA("TextLabel") then size = Vector2.new(0, size.Y) end
		local want = if on then TvSize.Fit(size, if most then most() else WINDOW) else 1
		if math.abs(want - now) > 0.005 then (scale :: UIScale).Scale = want end
	end
	grown[panel] = Fit
	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if on then Fit() end end)
	panel.Destroying:Once(function() grown[panel] = nil end)
	Fit()
end

local function Again()
	local now = Look()
	if now == on then return end
	on = now
	for _, fit in grown do fit() end
	for _, fn in listeners do task.spawn(fn) end
end
pcall(function() GuiService:GetPropertyChangedSignal("ViewportDisplaySize"):Connect(Again) end)

return TvSize
