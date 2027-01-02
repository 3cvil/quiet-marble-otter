

local Players = game:GetService("Players")

local Stations = require(script.Parent:WaitForChild("Stations"))
local player = Players.LocalPlayer
local LIKED = Stations.LIKED

local ICONS, ICON = "rbxassetid://72388626683358", 102
local ICON_NAMES = { "Play", "Pause", "Back", "Skip", "Shuffle", "Repeat", "RepeatOne", "Heart", "HeartFull", "Queue", "Home", "Search", "Library", "Down",
	"Dots", "Speaker", "Plus", "X", "Sound", "Left", "Mic", "Headphones", "Car", "Playlist", "Screen",
	"Check", "Pencil", "Bin", "PopOut", "Sliders",
	"Lock", "Unlock", "Jam", "Invite", "Leave" }
local COVERS, COVER = { "rbxassetid://81501600121476", "rbxassetid://109379935977838" }, 204
local COVERED = 0
for _, station in Stations.List do if not station.Plain then COVERED += 1 end end
local CARD = Color3.fromRGB(42, 42, 42)

local GROUNDS = {
	{ "f2c230", "e8577e", "1d2b53", "e9e2d0" }, { "e07a1f", "27231f", "b5472a", "e8cfa0" }, { "b3202a", "101114", "d9d9d6", "4a0d12" },
	{ "5b2fc2", "17122b", "c53ab0", "2a7de1" }, { "c2496b", "6b2a1c", "e7a84b", "f1dfc4" }, { "12905a", "f4b81f", "d63a2f", "0e4f63" },
	{ "c9ccd1", "1b1c1f", "7d1418", "3b3e45" }, { "1d3f78", "0f1a33", "7fa8d9", "3a2d63" },
	{ "6a1fb0", "b0246e", "2a2f8f", "7a1fa0" },
}

local Art = {}


function Art.Songs(station: number): { any }
	if Stations.List[station] then return Stations.List[station].Songs end
	local own = Stations.Own(player, station)
	local list = {}
	for _, id in Stations.Read(if station == LIKED then player:GetAttribute("LikedSongs") elseif own then own.Songs else "") do table.insert(list, Stations.Songs[id]) end
	return list
end


function Art.StationName(station: number, target: Instance?): string
	if station == LIKED then return "Liked Songs" end
	if Stations.List[station] then return Stations.List[station].Name end
	local name = target and target:GetAttribute("RadioName")
	local own = Stations.Own(player, station)
	return name or (if own then own.Name else "")
end


function Art.Ground(station: number, song: any?): Color3
	if station == LIKED and not song then return Color3.fromRGB(64, 52, 168) end
	if not song and station > LIKED then
		song = Art.Songs(station)[1]
		if not song then return Color3.fromRGB(70, 70, 70) end
	end
	local n = 0
	if song then
		station = song.Station
		n = (table.find(Stations.List[station].Songs, song) :: number) - (if station == 1 then 1 else 0)
	end
	local h, s, v = Color3.fromHex(GROUNDS[station][n % 4 + 1]):ToHSV()
	return Color3.fromHSV(h, s, math.clamp(v, 0.3, 0.5))
end

function Art.SetIcon(image: any, name: string)
	local i = (table.find(ICON_NAMES, name) :: number) - 1
	image.Image, image.ImageRectSize = ICONS, Vector2.new(ICON, ICON)
	image.ImageRectOffset = Vector2.new(i % 5 * ICON, i // 5 * ICON)
end


function Art.SetCover(image: any, station: number, song: any?)
	if not song and station > LIKED then
		song = Art.Songs(station)[1]
		if not song then
			image.BackgroundColor3 = CARD
			Art.SetIcon(image, "Playlist")
			return
		end
	end
	local list = Stations.List[if song then song.Station else station]
	if list and list.Plain then
		image.BackgroundColor3 = Art.Ground(station, song)
		Art.SetIcon(image, "Speaker")
		return
	end
	local i = if song then (if song.Cover then COVERED + song.Cover else song.Station) elseif station == LIKED then 0 else station
	image.Image, image.ImageRectSize = COVERS[i // 25 + 1], Vector2.new(COVER, COVER)
	image.ImageRectOffset = Vector2.new(i % 5 * COVER, i % 25 // 5 * COVER)
end

return Art
