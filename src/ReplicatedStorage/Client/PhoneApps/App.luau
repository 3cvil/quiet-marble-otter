



local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local DayNight = require(ReplicatedStorage:WaitForChild("DayNight"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local ShownAs = require(ReplicatedStorage:WaitForChild("ShownAs"))

local player = Players.LocalPlayer
local WHITE = Color3.new(1, 1, 1)
local MIDDLE = Vector2.new(0.5, 0.5)
local HOLD, FADE = 0.2, 0.15


local LOGOS, HOME, MUSIC = "rbxassetid://139642153606386", "rbxassetid://104513198782308", "rbxassetid://72388626683358"
local ICONS: { [string]: { any } } = {
	Bank = { LOGOS, 0 }, Bag = { LOGOS, 3 }, People = { LOGOS, 4 }, Shop = { LOGOS, 5 }, House = { LOGOS, 8 }, Car = { LOGOS, 9 }, Leaf = { LOGOS, 10 },
	Gift = { LOGOS, 12 }, Bolt = { LOGOS, 13 }, Phone = { LOGOS, 20 }, Message = { LOGOS, 1 }, Washer = { LOGOS, 6 },
	Left = { HOME, 0 }, Plus = { HOME, 3 }, Check = { HOME, 5 }, Wallet = { HOME, 11 },
	Play = { MUSIC, 0 }, Down = { MUSIC, 13 }, Arrow = { MUSIC, 19 }, X = { MUSIC, 17 }, Lock = { MUSIC, 30 }, AddPerson = { MUSIC, 33 },
}

return function(kit: any)
	local App: any = kit
	local New, Corner, glass = kit.New, kit.Corner, kit.Glass
	App.Middle, App.White = MIDDLE, WHITE
	App.Left, App.Centre, App.Right = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

	function App.Font(family: string, weight: Enum.FontWeight?): Font
		return Font.new(("rbxasset://fonts/families/%s.json"):format(family), weight or Enum.FontWeight.Regular)
	end


	function App.Writer(font: Font, ink: Color3): (string, number, { [string]: any }) -> any
		return function(text: string, size: number, props: { [string]: any })
			props.FontFace, props.TextColor3 = props.FontFace or font, props.TextColor3 or ink
			return kit.Text(text, size, props)
		end
	end

	function App.Money(amount: number): string
		return if amount < 0 then "-" .. ShopCatalog.Format(-amount) else ShopCatalog.Format(amount)
	end


	function App.Up(name: string): boolean return kit.IsOpen() and kit.Current() == name end


	function App.Time(): string return DayNight.Format(DayNight.Clock()) end


	function App.Metres(at: Vector2?): number?
		local MapMarkers = require(ReplicatedStorage.Client.MapMarkers)
		local here = MapMarkers.Here()
		if not at or not here then return nil end
		return (at - Vector2.new(here.X, here.Z)).Magnitude * MapMarkers.METRE
	end
	function App.Far(at: Vector2?): string?
		local metres = App.Metres(at)
		return metres and ("%s m"):format((ShopCatalog.Format(math.round(metres)):gsub("%$", "")))
	end

	function App.SetIcon(image: any, name: string)
		local sheet, at = ICONS[name][1], ICONS[name][2]
		image.Image, image.ImageRectOffset = sheet, Vector2.new(at % 5, at // 5) * 102
	end
	function App.Icon(name: string, size: number, colour: Color3, props: { [string]: any }): any
		local image = New("ImageLabel", { BackgroundTransparency = 1, ImageColor3 = colour, ImageRectSize = Vector2.new(102, 102), Size = UDim2.fromOffset(size, size),
			AnchorPoint = MIDDLE, Position = UDim2.fromScale(0.5, 0.5) })
		App.SetIcon(image, name)
		for key, value in props do image[key] = value end
		return image
	end


	function App.Button(props: { [string]: any }, down: Color3, children: { Instance }?): (any, (Color3, Color3) -> ())
		local button = New("TextButton", { Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, children)
		for key, value in props do if key ~= "Parent" then button[key] = value end end
		local rest = button.BackgroundColor3
		local function Show()
			local state = button.GuiState
			button.BackgroundColor3 = if state == Enum.GuiState.Press then down elseif state == Enum.GuiState.Hover then rest:Lerp(down, 0.5) else rest
		end
		button:GetPropertyChangedSignal("GuiState"):Connect(Show)
		button.Parent = props.Parent
		return button, function(newRest: Color3, newDown: Color3)
			rest, down = newRest, newDown
			Show()
		end
	end


	function App.List(props: { [string]: any }, gap: number?): any
		return New("ScrollingFrame", {
			BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Size = props.Size or UDim2.fromScale(1, 1),
			Position = props.Position or UDim2.new(), Parent = props.Parent,
		}, { New("UIListLayout", { Padding = UDim.new(0, gap or 0), SortOrder = Enum.SortOrder.LayoutOrder }) })
	end
	function App.Clear(parent: Instance)
		for _, child in parent:GetChildren() do
			if child:IsA("GuiObject") then child:Destroy() end
		end
	end
	function App.Line(colour: Color3, props: { [string]: any }): any
		local line = New("Frame", { BackgroundColor3 = colour, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1) })
		for key, value in props do line[key] = value end
		return line
	end


	function App.Face(id: any, name: string, size: number, back: Color3, ink: Color3, props: { [string]: any }): any
		local real = type(id) == "number" and ShownAs.Pictured(id)
		local face = New(if real then "ImageLabel" else "TextLabel", { Name = "Face", BackgroundColor3 = back, Size = UDim2.fromOffset(size, size) }, { Corner(size // 2) })
		if real then
			face.Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(id)
		else
			face.Text, face.TextColor3, face.TextSize = name:sub(1, 1), ink, math.floor(size * 0.46)
			face.FontFace = App.Font("Roboto", Enum.FontWeight.Bold)
		end
		for key, value in props do face[key] = value end
		return face
	end


	function App.View(page: any, name: string): any
		return New("Frame", { Name = name, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = page })
	end
	function App.Turn(page: any, view: any)
		for _, other in page:GetChildren() do
			if other:IsA("Frame") then other.Visible = other == view end
		end
		App.Pick(view)
	end

	function App.Pick(root: any)
		local from = GuiService.SelectedObject
		if not from or not from:IsDescendantOf(glass) then return end
		for _, object in root:GetDescendants() do
			if not object:GetAttribute("PadFirst") then continue end
			local at, shown = object, object.Visible
			while at ~= glass and shown do at, shown = at.Parent, at.Visible end
			if shown then
				GuiService.SelectedObject = object
				return
			end
		end
	end


	function App.Screen(name: string, colour: Color3, top: Color3, low: Color3?): any
		local page = kit.Page(name)
		page.CanvasSize, page.ScrollingEnabled = UDim2.new(), false
		page.BackgroundTransparency, page.BackgroundColor3 = 0, colour
		kit.Skins[name] = { Top = top, Low = low or colour }
		return page
	end


	local waiting: { [string]: { Colour: Color3, Draw: (any) -> () } } = {}
	function App.Splash(name: string, colour: Color3, draw: (any) -> ())
		waiting[name] = { Colour = colour, Draw = draw }
	end
	local up: any = nil
	function App.ShowSplash(name: string)
		if up then up:Destroy() up = nil end
		local splash = waiting[name]
		if not splash then return end
		waiting[name] = nil
		if GuiService.ReducedMotionEnabled then return end
		local cover = New("CanvasGroup", { Name = "Splash", Active = true, BackgroundColor3 = splash.Colour, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 4 }, { Corner(26) })
		splash.Draw(cover)
		for _, object in cover:GetDescendants() do
			if object:IsA("GuiObject") then object.ZIndex = 4 end
		end
		cover.Parent = glass
		up = cover
		kit.Bars(splash.Colour)
		task.delay(HOLD, function()
			if up ~= cover then return end
			kit.Bars()
			local fade = TweenService:Create(cover, TweenInfo.new(FADE, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { GroupTransparency = 1 })
			fade.Completed:Once(function()
				cover:Destroy()
				if up == cover then up = nil end
			end)
			fade:Play()
		end)
	end

	return App
end
