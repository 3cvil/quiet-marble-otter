--!strict





local player = game:GetService("Players").LocalPlayer

local Effects: { [string]: any } = {}


function Effects.Replaying(): boolean return player:GetAttribute("Replaying") == true end

return Effects
