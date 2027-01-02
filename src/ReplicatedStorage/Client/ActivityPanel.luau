



local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TopStack = require(script.Parent:WaitForChild("TopStack"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local ActivityPanel = {}

function ActivityPanel.New(name: string, small: boolean?, dark: boolean?)
	local theme, Make = UIStyle.Current(), UIStyle.Make
	local beside = small and UIStyle.Touch()
	local gui = Make("ScreenGui", { Name = name, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 12, Enabled = false,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	local holder = Make("Frame", { Name = "Holder", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0),
		AutomaticSize = Enum.AutomaticSize.XY, Parent = gui }, {
		Make("UIListLayout", { FillDirection = if beside then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical, VerticalAlignment = if beside then Enum.VerticalAlignment.Center else Enum.VerticalAlignment.Top, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local panel = Make("Frame", { Name = "Panel", LayoutOrder = 1, Size = UDim2.fromOffset(if beside then 0 else 300, if small then 36 else 42),
		AutomaticSize = if beside then Enum.AutomaticSize.X else Enum.AutomaticSize.None, BackgroundTransparency = 1, Parent = holder })
	local function Line(lineName: string, y: number, size: number): TextLabel
		local label = Make("TextLabel", { Name = lineName, BackgroundTransparency = 1, Position = UDim2.fromOffset(if beside then 0 else 8, y),
			Size = if beside then UDim2.fromOffset(0, size + 4) else UDim2.new(1, -16, 0, size + 4), AutomaticSize = if beside then Enum.AutomaticSize.X else Enum.AutomaticSize.None,
			FontFace = theme.Bold, TextSize = size, TextColor3 = Color3.new(1, 1, 1), Text = "", Parent = panel })
		UIStyle.Outline(label)
		return label
	end
	local button = UIStyle.WordButton("", { Name = "Action", LayoutOrder = 2, Size = UDim2.fromOffset(0, if UIStyle.Touch() then 44 elseif small then 18 else 26), AutomaticSize = Enum.AutomaticSize.X,
		TextSize = if small then 13 else 18, TextColor3 = if small and not beside then Color3.new(1, 1, 1) else Color3.fromRGB(232, 192, 92), Visible = false, Parent = holder })
	Make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = button })
	if dark then
		holder:SetAttribute("KeepColour", true)
		holder.BackgroundColor3, holder.BackgroundTransparency = Color3.new(), 0.35
		Make("UICorner", { CornerRadius = UDim.new(0, 6), Parent = holder })
		Make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), Parent = holder })
	end
	TopStack.Track(holder, if small then TopStack.Order.Tip else TopStack.Order.Activity, dark)
	local function Show(on: boolean)
		gui:SetAttribute("Wanted", on)
		gui.Enabled = on
	end
	return { Gui = gui, Show = Show, Holder = holder, Top = Line("Top", 0, if small then 15 else 18), Bottom = Line("Bottom", if small then 18 else 22, if small then 13 else 15), Button = button }
end

return ActivityPanel
