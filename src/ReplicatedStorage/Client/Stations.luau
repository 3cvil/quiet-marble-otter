


local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local Stations = {}


Stations.List = {
	{ Name = "Brimsdon FM", Genre = "Local", Colour = Color3.fromRGB(255, 235, 120), Songs = {
		{ 126423680384162, "The Toughest Needs a Granny", 169.2, 0.158, "Studio Studios" },
		{ 80784617213681, "Well-Oiled Case", 180.8, 0.202, "Studio Studios" },
		{ 80286805927983, "Pink Bags Missing", 154, 0.185, "Studio Studios" },
		{ 100137526011321, "Pink Bags, Rain Still", 146.8, 0.168, "Studio Studios" },
		{ 126027971454274, "Hello Kitty Heist", 173.16, 0.189, "Studio Studios" },
		{ 71283962263138, "For My Girl", 117.92, 0.188, "Studio Studios" },
		{ 80174158101701, "Landing Light On", 99.96, 0.18, "Studio Studios" },
		{ 132437999285240, "Grow Lasagne Grow", 233.61, 0.187, "Studio Studios", Bare = true },
	} },
	{ Name = "Block FM", Genre = "Hip-hop", Colour = Color3.fromRGB(255, 176, 60), Songs = {
		{ 104744421174591, "Titati", 160.48, 0.355, "Wiipa Beatz" },
		{ 72317292113924, "Gangsta Boogie", 224.74, 0.238, "96 Beats" },
		{ 127559941651252, "Chill Jazz Rap", 121.72, 0.274, "Mr Mystery" },
		{ 130573920128257, "Rotten Core", 227.03, 0.231, "Demolish Beatz" },
		{ 108946028657445, "Old 90", 174.11, 0.26, "jair mauleon" },
	} },
	{ Name = "Drill 24/7", Genre = "Drill", Colour = Color3.fromRGB(235, 84, 78), Songs = {
		{ 77147911349059, "NY Drill Ritual", 123.46, 0.597, "Jersey Drill" },
		{ 136763125195329, "Drillanos", 214.2, 0.228, "P3k Production" },
		{ 129323104765799, "Mountain Heartache", 129.44, 0.227, "Taoufik3" },
		{ 104884358671827, "Drill Beat", 166.29, 0.221, "DJ DEKO" },
		{ 107491422176664, "Chicago Drill 3", 112.2, 0.17, "BANDO KEV" },
	} },
	{ Name = "Trap House", Genre = "Trap", Colour = Color3.fromRGB(180, 120, 255), Songs = {
		{ 126878209941024, "Determination, Pt. 2", 181.71, 0.286, "MusicX9BeatS" },
		{ 81027425424909, "Lowrider Bounce", 230.56, 0.154, "No Copyright Gaming Music" },
		{ 126788340735942, "Trendsetter", 155.52, 0.367, "MusicX9BeatS" },
		{ 106952696092637, "Trap Beat", 134, 0.163, "UBHI" },
		{ 82483422267869, "Hard 808", 168.5, 0.458, "YBeats" },
	} },
	{ Name = "Soul Food", Genre = "Soul and funk", Colour = Color3.fromRGB(255, 130, 170), Songs = {
		{ 9046546370, "Give You All My Love", 192.68, 0.11, "Hard" },
		{ 91950040325761, "Golden Brown Cadillac", 212.4, 0.138, "FUNK ROOTS" },
		{ 93646513524563, "Wanted More", 168.16, 0.158, "Country Man Empire Productions" },
		{ 118330226137149, "Keep the Groove Alive", 179.76, 0.237, "SoulFunkNK" },
		{ 74987774974470, "The Other Side of Maybe", 221.97, 0.137, "Vintage Soul Funk" },
	} },
	{ Name = "La Calle", Genre = "Latin", Colour = Color3.fromRGB(90, 210, 130), Songs = {
		{ 133109240245022, "Dandole", 139.16, 0.321, "Wexty Beats" },
		{ 118308000489225, "Mil Espejos", 202.2, 0.221, "DJKBCN" },
		{ 1837304783, "Salsa en la Calle", 139.28, 0.255, "Pana Black" },
		{ 120970561283847, "Reggaeton y Gasolina", 186.52, 0.235, "GrooveGram" },
		{ 102401025257246, "Metele Sazon", 226.25, 0.227, "DJ A-JUICE" },
	} },
	{ Name = "Loud", Genre = "Rock", Colour = Color3.fromRGB(205, 208, 214), Songs = {
		{ 1842801942, "Full Force", 245.83, 0.258, "Tim Besamusca" },
		{ 1836019934, "Angry Guitar Riff", 157.58, 0.233, "Robin Dall Anese" },
		{ 1842948977, "Radioactive", 157.87, 0.296, "Tobias James" },
		{ 9043951275, "Metal Heroes", 116.79, 0.283, "Rockshop" },
	} },
	{ Name = "After Hours", Genre = "Chill", Colour = Color3.fromRGB(100, 170, 255), Songs = {
		{ 73273040976638, "Luxe Life", 163.56, 0.159, "Ryan Huntley Andrews" },
		{ 75183388022973, "Calm Jazz Rap", 125.22, 0.204, "Mr Mystery" },
		{ 79236270874488, "Andonanonanon", 133.68, 0.189, "Ryan Huntley Andrews" },
		{ 140540895363496, "444 Vibes", 132.08, 0.136, "Lofi Only" },
	} },
	{ Name = "Wobble", Genre = "Dubstep", Colour = Color3.fromRGB(170, 60, 255), Plain = true, Songs = {
		{ 139297454068334, "Dubstep", 240.46, 0.343, "Lowifer" },
		{ 1847588120, "Epic Steps A", 131.48, 0.245, "Anselm Kreuzer" },
		{ 136266951088751, "Heavy Drops & Energy", 182.43, 0.157, "Love Sleep Repeat" },
		{ 134308919585357, "Cyber Aurora", 174.43, 0.324, "The Bass Maker India" },
		{ 137370718943178, "Chicken Stars", 94.83, 0.171, "Neon Dub Oracle" },
		{ 1839931160, "8 Bit Dubstep", 145.25, 0.213, "Juice Music" },
	} },
}

Stations.LIKED = 100
Stations.OWN_MAX, Stations.NAME_MAX = 15, 24
Stations.Songs = {}
Stations.All = {}

local EVEN = 0.2
local covers = 0
for i, station in Stations.List do
	for _, song in station.Songs do
		song.Gain = math.clamp(EVEN / song[4], 0.3, 1.8)
		song.Station = i
		Stations.Songs[song[1]] = song
		table.insert(Stations.All, song)

		if not song.Bare then covers += 1 end
		song.Cover = if song.Bare then nil else covers
	end
end


function Stations.Now(target: Instance?): (any, number, any, boolean)
	local song = target and Stations.Songs[target:GetAttribute("RadioSong") or 0]
	if not target or not song then return nil, 0, nil, false end
	local after = Stations.Songs[target:GetAttribute("RadioNext") or 0]
	local paused = target:GetAttribute("RadioPaused")
	if paused then return song, paused, after, true end
	local at = workspace:GetServerTimeNow() - (target:GetAttribute("RadioStart") or 0)

	if at >= song[3] and after then return after, at - song[3], nil, false end
	return song, math.clamp(at, 0, song[3]), after, false
end


function Stations.Read(text: any): { number }
	local ids = {}
	for id in string.gmatch(if type(text) == "string" then text else "", "%d+") do
		local song = Stations.Songs[tonumber(id) :: number]
		if song then table.insert(ids, song[1]) end
	end
	return ids
end


local read: { [Player]: { Text: string, List: { any } } } = {}
function Stations.OwnAll(player: Player): { any }
	local text = player:GetAttribute("Playlists") or "[]"
	local had = read[player]
	if not had or had.Text ~= text then
		had = { Text = text, List = HttpService:JSONDecode(text) }
		read[player] = had
	end
	return had.List
end
Players.PlayerRemoving:Connect(function(player) read[player] = nil end)
function Stations.Own(player: Player, station: number): any?
	for _, own in Stations.OwnAll(player) do
		if own.Id == station then return own end
	end
	return nil
end

local BY_RADIO = 10


function Stations.RadioBy(character: Model?): BasePart?
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return nil end
	for _, radio in CollectionService:GetTagged("HouseRadio") do
		if radio:IsDescendantOf(workspace) and (radio.Position - root.Position).Magnitude < BY_RADIO then return radio end
	end
	return nil
end



function Stations.Target(player: Player): Instance?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid then return nil end
	return Stations.StereoOf(humanoid.SeatPart) or (if player:GetAttribute("Jam") then nil else Stations.RadioBy(character)) or player
end


function Stations.Locked(player: Player, target: Instance?): boolean
	local rig = target and target:FindFirstChild("Car Rig")
	local seat = rig and rig:FindFirstChild("DriverSeat") :: VehicleSeat?
	local driver = seat and seat.Occupant and Players:GetPlayerFromCharacter(seat.Occupant.Parent)
	return driver ~= nil and driver ~= player and driver:GetAttribute("RadioLock") == true
end

function Stations.Jam(player: Player): { Player }
	local host, list = player:GetAttribute("Jam"), {}
	if not host then return list end
	for _, other in Players:GetPlayers() do
		if other:GetAttribute("Jam") == host then table.insert(list, if other.UserId == host then 1 else #list + 1, other) end
	end
	return list
end

function Stations.Wearing(player: Player): boolean
	local character = player.Character
	return character ~= nil and character:GetAttribute("Headphones") ~= nil
end


function Stations.StereoOf(seat: BasePart?): Model?
	local car = require(script.Parent.CarExit).CarOf(seat)
	if not car or car:GetAttribute("Bicycle") or car:GetAttribute("Wrecked") then return nil end
	return car
end

return Stations
