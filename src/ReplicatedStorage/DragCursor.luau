


local UserInputService = game:GetService("UserInputService")


local OPEN_HAND = "rbxasset://textures/Cursors/DragDetector/HoverCursor.png"
local CLOSED_HAND = "rbxasset://textures/Cursors/DragDetector/ActivatedCursor.png"

local DragCursor = {}
local hovering, grabbing = {}, {}
local saved: string?

local function Update()
	local icon = if next(grabbing) then CLOSED_HAND elseif next(hovering) then OPEN_HAND else nil
	if icon then
		if saved == nil then saved = UserInputService.MouseIcon end
		if UserInputService.MouseIcon ~= icon then UserInputService.MouseIcon = icon end
	elseif saved ~= nil then
		if UserInputService.MouseIcon == OPEN_HAND or UserInputService.MouseIcon == CLOSED_HAND then
			UserInputService.MouseIcon = saved
		end
		saved = nil
	end
end

function DragCursor.Hover(key: any, on: boolean)
	hovering[key] = if on then true else nil
	Update()
end

function DragCursor.Grab(key: any, on: boolean)
	grabbing[key] = if on then true else nil
	Update()
end


function DragCursor.Watch(object: GuiObject)
	object.MouseEnter:Connect(function() DragCursor.Hover(object, true) end)
	object.MouseLeave:Connect(function() DragCursor.Hover(object, false) end)
	object.Destroying:Connect(function()
		hovering[object], grabbing[object] = nil, nil
		Update()
	end)
end


function DragCursor.Clear(key: any)
	hovering[key], grabbing[key] = nil, nil
	Update()
end

return DragCursor
