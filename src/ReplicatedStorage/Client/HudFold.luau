--!strict





local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local FoldLayout = require(script.Parent:WaitForChild("FoldLayout"))
local HudLayout = require(script.Parent:WaitForChild("HudLayout"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local THEME: any = UIStyle.Current()
local BOX = THEME.HudBox or THEME.Small
local WHITE = Color3.new(1, 1, 1)


local GLYPHS: { [string]: { { number } } } = {
	Minus = { { -0.2, 0, 0.2, 0 } },
	Plus = { { -0.2, 0, 0.2, 0 }, { 0, -0.2, 0, 0.2 } },
	More = { { 0, -0.25, 0.25, -0.25 }, { 0.25, -0.25, 0.25, 0 }, { -0.25, 0.25, 0, 0.25 }, { -0.25, 0, -0.25, 0.25 } },
	Less = { { 0.1, -0.1, 0.3, -0.1 }, { 0.1, -0.3, 0.1, -0.1 }, { -0.3, 0.1, -0.1, 0.1 }, { -0.1, 0.1, -0.1, 0.3 } },
}

local HudFold = { Open = 0, Folded = 1, Large = 2 }
local before: { [string]: number } = {}

function HudFold.Is(id: string, how: number): boolean return HudLayout.Get(id).f == how end


function HudFold.Fold(id: string)
	local now = HudLayout.Get(id).f
	if now ~= HudFold.Folded then before[id] = now end
	HudLayout.Choose(id, "f", if now == HudFold.Folded then before[id] or HudFold.Open else HudFold.Folded)
end
function HudFold.Resize(id: string)
	HudLayout.Choose(id, "f", if HudFold.Is(id, HudFold.Large) then HudFold.Open else HudFold.Large)
end

local function Button(id: string, parent: Instance, press: () -> ()): (TextButton, (string, Vector2, number) -> ())
	local button: TextButton = UIStyle.Make("TextButton", { Name = id .. "Fold", Text = "", BackgroundTransparency = 1, AutoButtonColor = false, Selectable = false,
		Visible = false, ZIndex = 80, Parent = parent })
	local face: Frame = UIStyle.Make("Frame", { Name = "Face", AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 81, Parent = button })
	UIStyle.Dress(face, BOX)
	local function Hover(on: boolean)
		face.BackgroundTransparency = if on then THEME.Row.Selected else BOX.Transparency
		HudLayout.Fade(id, button)
	end
	button.MouseEnter:Connect(function() Hover(not UIStyle.Touch()) end)
	button.MouseLeave:Connect(function() Hover(false) end)
	button.Activated:Connect(function() press() end)
	local drawn = ""
	return button, function(glyph: string, middle: Vector2, size: number)
		face.Position, face.Size = UDim2.fromOffset(math.round(middle.X), math.round(middle.Y)), UDim2.fromOffset(size, size)
		if drawn == glyph .. size then return end
		drawn = glyph .. size
		for _, line in face:GetChildren() do if line.Name == "Line" then line:Destroy() end end
		for _, line in GLYPHS[glyph] do
			local x, y, toX, toY = math.round(line[1] * size), math.round(line[2] * size), math.round(line[3] * size), math.round(line[4] * size)
			UIStyle.Make("Frame", { Name = "Line", BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 82,
				Position = UDim2.new(0.5, x - 1, 0.5, y - 1), Size = UDim2.fromOffset(toX - x + 2, toY - y + 2), Parent = face })
		end
		HudLayout.Fade(id, button)
	end
end



function HudFold.Add(id: string, object: GuiObject, corner: Vector2, down: boolean, more: (() -> ())?)
	local parent = object.Parent :: GuiBase2d
	local fold, drawFold = Button(id, parent, function() HudFold.Fold(id) end)
	local size, drawMore = Button(id, parent, more or function() HudFold.Resize(id) end)

	local function Place()
		local folded, touch, pad = HudFold.Is(id, HudFold.Folded), UIStyle.Touch(), UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
		local scale = object:FindFirstChildOfClass("UIScale")
		local by = if scale then scale.Scale else 1
		local from = object.AbsolutePosition + Vector2.new(object.AbsoluteSize.X - corner.X * by, corner.Y * by)
		local stick = HudLayout.Object("Stick")
		for i, button in { fold, size } do
			local middle, at: Vector2?, press = FoldLayout.Button(i - 1, from, by, touch, down)
			if touch and stick then at = FoldLayout.Clear(middle, at :: Vector2, press, stick.AbsolutePosition, stick.AbsoluteSize) end
			button.Visible = object.Visible and not pad and at ~= nil and (i == 1 or not folded)
			if not at then continue end
			local place = at - parent.AbsolutePosition
			button.Position, button.Size = UDim2.fromOffset(math.round(place.X), math.round(place.Y)), UDim2.fromOffset(math.round(press), math.round(press))
			local draw = if i == 1 then drawFold else drawMore
			draw(if i == 2 then (if HudFold.Is(id, HudFold.Large) then "Less" else "More") elseif folded then "Plus" else "Minus",
				middle - at, math.round(FoldLayout.Face(touch) * by))
		end
	end
	HudLayout.Watch(id, function()
		Place()
		for _, button in { fold, size } do HudLayout.Fade(id, button) end
	end)
	HudLayout.Placed:Connect(function(moved: string) if moved == id or moved == "Stick" then Place() end end)
	object:GetPropertyChangedSignal("Visible"):Connect(Place)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(Place)
end


function HudFold.Rows(): { { Text: string, Run: () -> () } }
	local rows = {}
	local function Add(text: string, run: () -> ()) table.insert(rows, { Text = text, Run = run }) end
	for _, id in { "Map", "Crew", "Keys" } do
		if not HudLayout.On(id) or (id == "Crew" and not Players.LocalPlayer:GetAttribute("CrewId")) then continue end
		local folded = HudFold.Is(id, HudFold.Folded)
		Add((if folded then "Open " else "Fold ") .. id:lower(), function() HudFold.Fold(id) end)
		if id ~= "Crew" and not folded then
			Add((if HudFold.Is(id, HudFold.Large) then "Smaller " else "Bigger ") .. id:lower(), function() HudFold.Resize(id) end)
		end
	end
	return rows
end

return HudFold
