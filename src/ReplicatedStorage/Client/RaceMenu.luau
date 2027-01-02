

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local ActivityConfig = require(ReplicatedStorage:WaitForChild("ActivityConfig"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local ShownAs = require(ReplicatedStorage:WaitForChild("ShownAs"))
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("FriendRace")
local player = Players.LocalPlayer

local RaceMenu = {
	Lobby = nil :: any,
	Racing = false,
	Making = nil :: { { number } }?,
	Make = nil :: any,
	Finish = nil :: any,
	Undo = nil :: any,
	Open = nil :: any,
}

local laps = 1

function RaceMenu.Routes(): { any }
	local ok, list = pcall(HttpService.JSONDecode, HttpService, player:GetAttribute("RaceRoutes") or "[]")
	return if ok and type(list) == "table" then list else {}
end


function RaceMenu.Build(menu)
	local items = {}
	local function Add(text: string, run: () -> ()) table.insert(items, { Text = text, Run = run }) end
	local function Send(...) remote:FireServer(...) menu.Close() end

	if RaceMenu.Racing then
		Add("Leave race", function() Send("Leave") end)
	elseif RaceMenu.Making then
		local length, last = 0, nil
		for _, point in RaceMenu.Making do
			local at = Vector2.new(point[1], point[2])
			if last then length += (at - last).Magnitude end
			last = at
		end
		if length >= 200 then
			Add("Save as a lap", function() menu.Close() RaceMenu.Finish(true) end)
			Add("Save, finish here", function() menu.Close() RaceMenu.Finish(false) end)
		end
		if #RaceMenu.Making >= 1 then Add("Undo point", function() menu.Close() RaceMenu.Undo() end) end
		Add("Cancel route", function() menu.Close() RaceMenu.Finish(nil) end)
	elseif RaceMenu.Lobby then
		if RaceMenu.Lobby.Host == player then
			Add("Start", function() Send("Start") end)
			Add("Invite everyone near", function() Send("Invite") end)
			Add("Invite", function()
				local root = player.Character and player.Character.PrimaryPart
				local people = {}
				for _, other in Players:GetPlayers() do
					if other == player or other:GetAttribute("Racing") then continue end
					local at = other.Character and other.Character.PrimaryPart
					table.insert(people, { Player = other, Far = if root and at then (at.Position - root.Position).Magnitude else math.huge })
				end
				table.sort(people, function(a, b) return a.Far < b.Far end)
				local list = {}
				for _, entry in people do
					table.insert(list, { Text = ShopCatalog.WithLevel(entry.Player, ShownAs.Name(entry.Player)), Run = function() remote:FireServer("Invite", entry.Player) menu.Back() end })
				end
				if #list == 0 then table.insert(list, { Text = "Nobody else here", Run = menu.Back }) end
				menu.Open({ Title = "Invite", Items = list })
			end)
			Add("Call it off", function() Send("Leave") end)
		else
			Add("Leave race", function() Send("Leave") end)
		end
	else
		local function Pick(title: string, route: any, loops: boolean, own: boolean)
			Add(title, function()
				local page = { Title = title, Items = {} }
				table.insert(page.Items, { Text = "Set up race", Run = function() Send("Host", route, laps) end })
				if loops then
					local row = { Text = "Laps: " .. laps }
					row.Run = function()
						laps = if laps >= 5 then 1 else laps + 1
						row.Text = "Laps: " .. laps
						menu.Redraw()
					end
					table.insert(page.Items, row)
				end
				if own then table.insert(page.Items, { Text = "Delete route", Run = function() Send("Delete", route) end }) end
				menu.Open(page)
			end)
		end
		local paid = {}
		for key, info in ActivityConfig do
			if info.Points and not info.Craft then table.insert(paid, { Key = key, Info = info }) end
		end
		table.sort(paid, function(a, b) return a.Info.Level < b.Info.Level end)
		for _, entry in paid do Pick(entry.Info.Race, entry.Key, true, false) end
		for i, route in RaceMenu.Routes() do Pick("Route " .. i, i, route.L == true, true) end
		Add("Make a route", function() menu.Close() RaceMenu.Make() end)
	end
	return { Title = "Races", Items = items }
end

return RaceMenu
