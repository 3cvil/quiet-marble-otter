--!strict

local Look = {}



type Icon = { Image: string, Back: Color3, Size: number }
local ICONS: { [string]: Icon } = {
	Bank = { Image = "rbxassetid://134672794013965", Back = Color3.fromRGB(22, 58, 112), Size = 0.8 },
	Messages = { Image = "rbxassetid://13021393445", Back = Color3.fromRGB(46, 200, 92), Size = 0.92 },
	Map = { Image = "rbxassetid://11345509329", Back = Color3.fromRGB(120, 196, 240), Size = 0.8 },
	Jobs = { Image = "rbxassetid://102442380584466", Back = Color3.fromRGB(240, 132, 32), Size = 1.05 },
	Guide = { Image = "rbxassetid://89532674667314", Back = Color3.fromRGB(250, 250, 252), Size = 0.84 },
	Crew = { Image = "rbxassetid://13489072599", Back = Color3.fromRGB(18, 18, 22), Size = 0.86 },
	Business = { Image = "rbxassetid://135661627604157", Back = Color3.fromRGB(12, 62, 46), Size = 0.98 },
	QuikClean = { Image = "rbxassetid://14154577141", Back = Color3.fromRGB(230, 232, 236), Size = 1 },
	Homes = { Image = "rbxassetid://81468654866378", Back = Color3.fromRGB(150, 214, 250), Size = 0.86 },
	Cars = { Image = "rbxassetid://80597530492338", Back = Color3.fromRGB(58, 60, 68), Size = 0.86 },
	Grow = { Image = "rbxassetid://135489201883477", Back = Color3.fromRGB(246, 250, 240), Size = 1.05 },
	Shop = { Image = "rbxassetid://111912041065359", Back = Color3.fromRGB(255, 206, 60), Size = 0.8 },
	Rewards = { Image = "rbxassetid://79129694958873", Back = Color3.fromRGB(214, 44, 56), Size = 1.05 },
	Skills = { Image = "rbxassetid://113196257207838", Back = Color3.fromRGB(92, 52, 200), Size = 0.8 },
	Emotes = { Image = "rbxassetid://17494061085", Back = Color3.fromRGB(16, 150, 160), Size = 1.1 },
	Report = { Image = "rbxassetid://78770748981112", Back = Color3.fromRGB(96, 14, 22), Size = 0.8 },
	Settings = { Image = "rbxassetid://83479607896489", Back = Color3.fromRGB(112, 116, 126), Size = 0.86 },
	Customise = { Image = "rbxassetid://114677299631929", Back = Color3.fromRGB(240, 96, 160), Size = 1.2 },
}

local LOGOS = "rbxassetid://139642153606386"
local SHEETS: { [string]: string } = { Guide = "rbxassetid://104513198782308" }
local LOGO_AT: { [string]: number } = { Bank = 0, Messages = 1, Map = 2, Jobs = 3, Crew = 4, Business = 5, QuikClean = 6, Spoonify = 7, Homes = 8, Cars = 9,
	Grow = 10, Runner = 5, Market = 5, Shop = 11, Rewards = 12, Skills = 13, Emotes = 14, Report = 15, Settings = 16, Clock = 17, Guide = 5 }
Look.Colours = {
	Bank = Color3.fromRGB(38, 140, 84), Messages = Color3.fromRGB(52, 168, 83), Map = Color3.fromRGB(52, 110, 220), Jobs = Color3.fromRGB(222, 134, 40),
	Crew = Color3.fromRGB(142, 68, 190), Business = Color3.fromRGB(186, 138, 40), QuikClean = Color3.fromRGB(40, 150, 165), Spoonify = Color3.fromRGB(62, 207, 110),
	Homes = Color3.fromRGB(206, 82, 62), Cars = Color3.fromRGB(64, 104, 176), Grow = Color3.fromRGB(92, 150, 62), Runner = Color3.fromRGB(122, 166, 28), Market = Color3.fromRGB(196, 98, 36), Shop = Color3.fromRGB(214, 70, 120),
	Rewards = Color3.fromRGB(205, 60, 60), Skills = Color3.fromRGB(232, 168, 30), Emotes = Color3.fromRGB(236, 120, 50), Report = Color3.fromRGB(190, 56, 56),
	Settings = Color3.fromRGB(98, 102, 112), Customise = Color3.fromRGB(120, 92, 214), Clock = Color3.fromRGB(70, 84, 130), Guide = Color3.fromRGB(206, 156, 52),
	Call = Color3.fromRGB(52, 92, 150), Sound = Color3.fromRGB(34, 120, 66),
} :: { [string]: Color3 }
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()

function Look.Shade(parent: Instance, colour: Color3)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(colour:Lerp(WHITE, 0.14), colour:Lerp(BLACK, 0.22))
	gradient.Parent = parent
end

function Look.Logo(name: string): ImageLabel?
	local at = LOGO_AT[name]
	if not at then return nil end
	local logo = Instance.new("ImageLabel")
	logo.BackgroundTransparency = 1
	logo.Image = SHEETS[name] or LOGOS
	logo.ImageRectSize = Vector2.new(102, 102)
	logo.ImageRectOffset = Vector2.new(at % 5, at // 5) * 102
	return logo
end


function Look.Icon(square: GuiObject, name: string)
	local icon = ICONS[name]
	local own = name == "Spoonify"
	square.BackgroundColor3 = WHITE
	Look.Shade(square, if icon then icon.Back elseif own then Color3.fromRGB(20, 22, 24) else Look.Colours[name])
	local logo = if icon then Instance.new("ImageLabel") else Look.Logo(name)
	if not logo then return end
	local size = if icon then icon.Size elseif own then 0.72 else 0.58
	if icon then
		logo.BackgroundTransparency = 1
		logo.Image = icon.Image
		logo.ScaleType = Enum.ScaleType.Fit
		if size == 1 then (square:FindFirstChildOfClass("UICorner") :: UICorner):Clone().Parent = logo end
	elseif own then
		logo.ImageColor3 = Look.Colours.Spoonify
	end
	logo.Name = "Logo"
	logo.AnchorPoint = Vector2.new(0.5, 0.5)
	logo.Position = UDim2.fromScale(0.5, 0.5)
	logo.Size = UDim2.fromScale(size, size)
	logo.Parent = square
end

return Look
