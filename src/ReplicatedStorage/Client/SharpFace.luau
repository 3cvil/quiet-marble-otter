

local SharpFace = {}

local FAINT, LOADS = 0.98, 0.7

function SharpFace.Of(head: Instance): Decal?
	local shell = head:FindFirstChild("SharpFace")
	local face = (shell or head):FindFirstChild("face")
	return if face and face:IsA("Decal") then face else nil
end


function SharpFace.Wear(head: Instance, look: string?)
	local own = SharpFace.Of(head)
	if not own or own:GetAttribute("Look") == look then return end
	own:SetAttribute("Look", look)
	local place = own.Parent :: Instance
	local to = if look then place:FindFirstChild(look) :: Decal? else own
	local function Show()
		for _, other in place:GetChildren() do
			if other:IsA("Decal") and (other == own or other:GetAttribute("Worn")) then other.Transparency = if other == to then 0 else FAINT end
		end
	end
	if to then return Show() end
	local new = own:Clone()
	new.Name, new.Texture, new.Transparency = look :: string, look :: string, FAINT
	new:SetAttribute("Look", nil)
	new:SetAttribute("Worn", true)
	new.Parent = place
	to = new
	task.delay(LOADS, function()
		if own:GetAttribute("Look") == look then Show() end
	end)
end

return SharpFace
