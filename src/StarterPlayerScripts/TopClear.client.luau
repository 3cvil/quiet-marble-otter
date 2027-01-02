

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = ReplicatedStorage:WaitForChild("Client")
local HudLayout = require(Client:WaitForChild("HudLayout"))
local HudSpec = require(ReplicatedStorage:WaitForChild("HudSpec"))
local NPCSpeech = require(Client:WaitForChild("NPCSpeech"))
local TopStack = require(Client:WaitForChild("TopStack"))

local player = Players.LocalPlayer
local BUBBLE = Vector2.new(300, 50)

TopStack.Avoid(function()
	local boxes = {}
	local function Add(at: Vector2, size: Vector2)
		table.insert(boxes, { Left = at.X, Top = at.Y, Right = at.X + size.X, Bottom = at.Y + size.Y })
	end
	for id in HudSpec.Widgets do
		if not HudLayout.Object(id) then continue end
		local at, size, live = HudLayout.Rect(id)
		if live and at and size then Add(at, size) end
	end
	local camera = workspace.CurrentCamera
	local bar, inset = GuiService.TopbarInset, GuiService:GetGuiInset().Y
	Add(Vector2.new(0, -inset), Vector2.new(bar.Min.X, inset))
	Add(Vector2.new(bar.Max.X, -inset), Vector2.new(math.max(camera.ViewportSize.X - bar.Max.X, 0), inset))

	for _, head in NPCSpeech.Heads(not player:GetAttribute("PromptsCovered")) do
		local point, onScreen = camera:WorldToViewportPoint(head.Position + Vector3.yAxis * NPCSpeech.Above(head))
		if onScreen and point.Z < 40 then Add(Vector2.new(point.X - BUBBLE.X / 2, math.max(point.Y - inset - BUBBLE.Y, TopStack.Fixed())), BUBBLE) end
	end
	return boxes
end)
