--!strict



local Players = game:GetService("Players")

local ShownAs = {}

function ShownAs.Name(player: Player): string
	return player:GetAttribute("ShownName") or player:GetAttribute("FreshName") or player.Name
end


function ShownAs.Other(player: Player): boolean
	return player:GetAttribute("ShownName") ~= nil
end


function ShownAs.Level(player: Player): number?
	return player:GetAttribute("ShownLevel")
end


function ShownAs.Also(player: Player): string?
	return if ShownAs.Name(player) == player.Name then player.DisplayName else nil
end


function ShownAs.Pictured(userId: number): boolean
	local player = Players:GetPlayerByUserId(userId)
	return player == nil or not ShownAs.Other(player)
end


function ShownAs.Picture(userId: number, size: number): string
	return if ShownAs.Pictured(userId) then ("rbxthumb://type=AvatarHeadShot&id=%d&w=%d&h=%d"):format(userId, size, size) else ""
end

return ShownAs
