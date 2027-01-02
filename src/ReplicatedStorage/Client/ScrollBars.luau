--!strict



local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local WIDTH, LEAST = 4, 24
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()

type Bar = { List: ScrollingFrame, Track: Frame, Thumb: Frame, Was: number }
type Menu = { Bars: { [ScrollingFrame]: Bar }, Added: RBXScriptConnection }
local menus: { [Instance]: Menu } = {}
local loop: RBXScriptConnection? = nil

local function Drop(bar: Bar)
	bar.Track:Destroy()
	if bar.List.Parent then bar.List.ScrollBarImageTransparency = bar.Was end
end

local function Add(menu: Menu, object: Instance)
	if not object:IsA("ScrollingFrame") or object.ScrollBarThickness == 0 or menu.Bars[object] then return end
	local gui = object:FindFirstAncestorWhichIsA("LayerCollector")
	if not gui then return end
	local thumb = UIStyle.Make("Frame", { Name = "Thumb", BackgroundColor3 = WHITE, BackgroundTransparency = 0.15, BorderSizePixel = 0 }, {
		UIStyle.Make("UICorner", { CornerRadius = UDim.new(1, 0) }),
		UIStyle.Make("UIStroke", { Color = BLACK, Transparency = 0.6, Thickness = 1 }),
	})
	local track = UIStyle.Make("Frame", { Name = "ScrollBar", BackgroundColor3 = WHITE, BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 1000,
		Visible = false }, { UIStyle.Make("UICorner", { CornerRadius = UDim.new(1, 0) }), thumb })
	track:SetAttribute("KeepColour", true)
	track.Parent = gui
	menu.Bars[object] = { List = object, Track = track, Thumb = thumb, Was = object.ScrollBarImageTransparency }
	object.ScrollBarImageTransparency = 1
end


local function Showing(list: ScrollingFrame): boolean
	local right = list.AbsolutePosition.X + list.AbsoluteSize.X - WIDTH
	local at: Instance? = list
	while at and not at:IsA("LayerCollector") do
		if at:IsA("GuiObject") then
			if not at.Visible then return false end
			if at ~= list and at.ClipsDescendants and (right < at.AbsolutePosition.X or right > at.AbsolutePosition.X + at.AbsoluteSize.X) then return false end
		end
		at = at.Parent
	end
	return at ~= nil and (at :: LayerCollector).Enabled
end

local function Place(bar: Bar)
	local list, track = bar.List, bar.Track
	local tall, all = list.AbsoluteWindowSize.Y, list.AbsoluteCanvasSize.Y
	local shown = all > tall + 4 and tall > LEAST and Showing(list)
	track.Visible = shown
	if not shown then return end
	local gui = track.Parent :: LayerCollector
	local scaler = gui:FindFirstChildOfClass("UIScale")
	local scale = if scaler then scaler.Scale else 1
	local corner = list.AbsolutePosition + Vector2.new(list.AbsoluteSize.X - WIDTH - 1, 2) - (gui :: any).AbsolutePosition
	track.Position = UDim2.fromOffset(corner.X / scale, corner.Y / scale)
	track.Size = UDim2.fromOffset(WIDTH / scale, (tall - 4) / scale)
	local size = math.max(LEAST / tall, tall / all)
	bar.Thumb.Size = UDim2.fromScale(1, size)
	bar.Thumb.Position = UDim2.fromScale(0, math.clamp(list.CanvasPosition.Y / (all - tall), 0, 1) * (1 - size))
end

return function(root: Instance, open: boolean)
	local menu = menus[root]
	if open and not menu and UIStyle.Touch() then
		local bars = {}
		local new: Menu = { Bars = bars, Added = nil :: any }
		new.Added = root.DescendantAdded:Connect(function(object) Add(new, object) end)
		menus[root] = new
		for _, object in root:GetDescendants() do Add(new, object) end
	elseif not open and menu then
		menus[root] = nil
		menu.Added:Disconnect()
		for _, bar in menu.Bars do Drop(bar) end
	end
	if next(menus) and not loop then
		loop = RunService.RenderStepped:Connect(function()
			for _, each in menus do
				for list, bar in each.Bars do
					if list:IsDescendantOf(game) then Place(bar)
					else
						each.Bars[list] = nil
						Drop(bar)
					end
				end
			end
		end)
	elseif loop and not next(menus) then
		loop:Disconnect()
		loop = nil
	end
end
