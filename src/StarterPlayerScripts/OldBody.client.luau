

local Players = game:GetService("Players")

local KEEP = 30

local waiting: { [Player]: { [Model]: true } } = {}



local function Clear(player: Player)
	local bodies = waiting[player]
	if not bodies then return end
	local here = player.Parent ~= nil
	local now = if here then player.Character else nil
	for character in bodies do
		if character == now then
			bodies[character] = nil
		elseif not character.Parent and (now or not here or player == Players.LocalPlayer) then
			bodies[character] = nil
			character:Destroy()
		end
	end
	if not (next(bodies) and here) then waiting[player] = nil end
end

local function Old(player: Player, character: Model)
	task.delay(KEEP, function()
		local bodies = waiting[player] or {}
		waiting[player] = bodies
		bodies[character] = true
		Clear(player)
	end)
end

local function Added(player: Player)
	player.CharacterRemoving:Connect(function(character) Old(player, character) end)
	player.CharacterAdded:Connect(function() Clear(player) end)
end
Players.PlayerAdded:Connect(Added)
for _, player in Players:GetPlayers() do Added(player) end

Players.PlayerRemoving:Connect(function(player)
	if player.Character then Old(player, player.Character) end
	task.delay(KEEP, Clear, player)
end)
