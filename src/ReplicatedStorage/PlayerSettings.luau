

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HudSpec = require(script.Parent:WaitForChild("HudSpec"))
local MenuRows = require(script.Parent:WaitForChild("MenuRows"))
local PhoneOrder = require(script.Parent:WaitForChild("PhoneOrder"))

local PlayerSettings = {}

PlayerSettings.Defaults = {
	CrosshairStyle = "Lines",
	CrosshairImage = 0,
	CrosshairSize = 1,
	CrosshairColour = "FFFFFF",
	CrosshairOffsetX = 0,
	CrosshairOffsetY = 0,
	MouseSensitivity = 1,
	MusicVolume = 1,
	MusicOthers = 1,
	MenuSounds = 1,
	MusicLyrics = 1,
	MusicWidget = 0, MusicWidgetX = 0.02, MusicWidgetY = 0.55, MusicWidgetW = 252, MusicWidgetH = 84,
	PhoneWallpaper = 1,
	PhoneHome = "",
	MenuRows = "",
	LayoutPc = "", LayoutPhone = "", LayoutTablet = "",
	MusicPhoneX = 0.215, MusicPhoneY = 0.12, MusicPhoneW = 210, MusicPhoneH = 76,
	MusicNoise = 0,
	MusicEq1 = 0, MusicEq2 = 0, MusicEq3 = 0, MusicEq4 = 0, MusicEq5 = 0, MusicEq6 = 0,
	MusicReverb = 0, MusicEcho = 0, MusicRound = 0,
	MusicPitch = 0, MusicBalance = 0,
	MusicEffect = 0,
	CameraMotion = 1,
	CarCamera = 1,
	Vibration = 1,
	AimSensitivity = 1,
	ShiftLockSide = 0,
	ShiftLockAim = 0,
	GunValues = 0,
	TeleportMap = 0,
	MapGrid = 1, MapMine = 1, MapCrew = 1, HudCompass = 0, SellHints = 1,
	MapShown = "",
	TipsSeen = "",
	WaypointColour = 7, WaypointIcon = 1,
	SilentAimRadius = 250,
	SilentAimChance = 50,
	SilentAimShots = 0,
	SilentAimHead = 10,
	FpsCounter = 0,
	Particles = 1,
	MenuLook = 2,
	LookVersion = 3,
	WalkStyle = 0,
	PistolGrip = 0,

	EspBox = 1, EspTracers = 1, EspNames = 1, EspHealth = 1, EspDistance = 1, EspGun = 1, EspBody = 0,
	EspRange = 2000,
	MenuPins = "", MenuAlerts = 1,
	MenuPlan = "",
}



PlayerSettings.WalkStyles = {
	{ "Normal", "Plain walk." },
	{ "Swagger", "Leaning back, shoulders rolling with each step." },
	{ "Hunched", "Head down, shoulders forward, hands low." },
}
PlayerSettings.PistolGrips = {
	{ "Straight", "Pistol held upright." },
	{ "Sideways", "Pistol on its side. Straightens when you aim." },
}
PlayerSettings.MusicBands = { 60, 150, 400, 1000, 2400, 15000 }
PlayerSettings.MusicEffects = { "Normal", "8D", "Hall", "Deep", "High", "Echo", "Muffled", "Old radio", "Wobble" }
PlayerSettings.Public = { "WalkStyle", "PistolGrip" }


PlayerSettings.CrosshairStyles = { "Lines", "Lines + dot", "Dot", "Circle", "T", "Static cross" }



PlayerSettings.Keys = {
	{ Id = "Fire", Label = "Fire", Default = "MouseButton1", Mouse = true },
	{ Id = "Aim", Label = "Aim", Default = "MouseButton2", Mouse = true },
	{ Id = "Shoulder", Label = "Swap shoulder", Default = "MouseButton3", Mouse = true },
	{ Id = "Sprint", Label = "Sprint (hold)", Default = "LeftShift" },
	{ Id = "Crouch", Label = "Crouch", Default = "C" },
	{ Id = "Map", Label = "Map (hold)", Default = "CapsLock" },
	{ Id = "MapToggle", Label = "Map (open / close)", Default = "M" },
	{ Id = "Reload", Label = "Reload", Default = "R" },
	{ Id = "Rack", Label = "Rack / charge", Default = "F" },
	{ Id = "FireMode", Label = "Fire mode", Default = "V" },
	{ Id = "Rail", Label = "Light / laser", Default = "T" },
	{ Id = "Lower", Label = "Lower gun", Default = "Z" },
	{ Id = "Unload", Label = "Unload", Default = "U" },
	{ Id = "Drop", Label = "Put down / give up", Default = "N" },
	{ Id = "DropTool", Label = "Drop held item", Default = "Backspace" },
	{ Id = "Kick", Label = "Kick / bash", Default = "Q" },
	{ Id = "Grab", Label = "Grab (fists)", Default = "T" },
	{ Id = "Horn", Label = "Horn", Default = "H" },
	{ Id = "CallCar", Label = "Personal vehicle", Default = "J" },
	{ Id = "Radio", Label = "Music", Default = "L" },
	{ Id = "RadioSkip", Label = "Skip song", Default = "Comma" },
	{ Id = "IndicateLeft", Label = "Indicate left (driving)", Default = "Q" },
	{ Id = "IndicateRight", Label = "Indicate right (driving)", Default = "E" },
	{ Id = "LookBack", Label = "Look back (driving, hold)", Default = "Z" },
	{ Id = "Seat", Label = "Change seat (in a car)", Default = "T" },
	{ Id = "CarKeys", Label = "Car seats and locks", Default = "N" },
	{ Id = "NightVision", Label = "Goggles", Default = "Semicolon" },
	{ Id = "Interaction", Label = "Actions", Default = "B" },
	{ Id = "Phone", Label = "Phone", Default = "P" },
	{ Id = "Emotes", Label = "Emotes", Default = "Period" },

	{ Id = "Menu", Label = "Interaction Menu", Default = "X" },
	{ Id = "Navigate", Label = "Pick with keys", Default = "BackSlash" },
	{ Id = "Settings", Label = "Settings", Default = "F2" },
	{ Id = "Controls", Label = "All controls", Default = "K" },
	{ Id = "Servers", Label = "Servers", Default = "F4" },
	{ Id = "Invite", Label = "Invite friends", Default = "F3" },
	{ Id = "Admin", Label = "Admin menu", Default = "F6", Staff = true },
}
PlayerSettings.KeyById = {}
for _, key in PlayerSettings.Keys do PlayerSettings.KeyById[key.Id] = key end
local MOUSE = { MouseButton1 = true, MouseButton2 = true, MouseButton3 = true }
for _, key in PlayerSettings.Keys do
	PlayerSettings.Defaults["Key" .. key.Id] = key.Default
end

local RESERVED = { W = true, A = true, S = true, D = true, Space = true, Escape = true, Slash = true, Tab = true, Backquote = true, Unknown = true, None = true }


function PlayerSettings.IsKey(name: string): boolean
	if name == "Unknown" or name == "None" then return false end
	local ok, code = pcall(function() return Enum.KeyCode[name] end)
	if not ok or typeof(code) ~= "EnumItem" then return false end
	return not (name:match("^Button") or name:match("^DPad") or name:match("^Thumbstick") or name:match("^Mouse")
		or name:match("^Gamepad") or name:match("^World") or name:match("Rate$") or name:match("Tilt$"))
end

function PlayerSettings.Bindable(name: any, mouseToo: boolean?): boolean
	if mouseToo and MOUSE[name] then return true end
	return type(name) == "string" and not RESERVED[name] and PlayerSettings.IsKey(name)
end


local SHORT = { BackSlash = "\\", Comma = "Comma", Period = "Period", Semicolon = ";", LeftBracket = "[", RightBracket = "]", Quote = "'", Equals = "=", Minus = "-",
	MouseButton1 = "LMB", MouseButton2 = "RMB", MouseButton3 = "MMB", LeftShift = "Shift", RightShift = "R Shift", CapsLock = "Caps", LeftControl = "Ctrl", RightControl = "R Ctrl",
	LeftAlt = "Alt", RightAlt = "R Alt", Return = "Enter", Backspace = "Bksp", Delete = "Del", One = "1", Two = "2", Three = "3",
	Four = "4", Five = "5", Six = "6", Seven = "7", Eight = "8", Nine = "9", Zero = "0" }
function PlayerSettings.KeyText(name: string): string
	return SHORT[name] or name
end

local RANGES = {
	Particles = { 0, 2 },
	FpsCounter = { 0, 1 },
	MusicPhoneX = { 0, 1 }, MusicPhoneY = { 0, 1 }, MusicPhoneW = { 210, 460 }, MusicPhoneH = { 76, 560 },
	MusicWidget = { 0, 2 }, MusicWidgetX = { 0, 1 }, MusicWidgetY = { 0, 1 }, MusicWidgetW = { 210, 460 }, MusicWidgetH = { 76, 560 },
	PhoneWallpaper = { 1, 2 ^ 53 },
	MenuLook = { 0, 3 },
	LookVersion = { 3, 3 },
	WalkStyle = { 0, #PlayerSettings.WalkStyles - 1 },
	PistolGrip = { 0, #PlayerSettings.PistolGrips - 1 },
	CrosshairImage = { 0, 2 ^ 53 },
	CrosshairSize = { 0.5, 3 },
	CrosshairOffsetX = { -100, 100 },
	CrosshairOffsetY = { -100, 100 },
	MouseSensitivity = { 0.1, 3 },
	AimSensitivity = { 0.1, 3 },
	CameraMotion = { 0, 1 },
	CarCamera = { 0.5, 4 },
	Vibration = { 0, 1 },
	MusicVolume = { 0, 3 }, MusicOthers = { 0, 1 }, MenuSounds = { 0, 1 },
	MusicLyrics = { 0, 1 },
	MusicNoise = { 0, 1 }, MusicReverb = { 0, 1 }, MusicEcho = { 0, 1 }, MusicRound = { 0, 1 }, MusicPitch = { -6, 6 }, MusicBalance = { -1, 1 },
	MusicEq1 = { -12, 12 }, MusicEq2 = { -12, 12 }, MusicEq3 = { -12, 12 }, MusicEq4 = { -12, 12 }, MusicEq5 = { -12, 12 }, MusicEq6 = { -12, 12 },
	MusicEffect = { 0, #PlayerSettings.MusicEffects - 1 },
	ShiftLockSide = { 0, 1 },
	ShiftLockAim = { 0, 1 },
	GunValues = { 0, 1 },
	MapGrid = { 0, 1 }, MapMine = { 0, 1 }, MapCrew = { 0, 1 }, HudCompass = { 0, 1 }, SellHints = { 0, 1 },
	WaypointColour = { 1, 12 }, WaypointIcon = { 1, 24 },
	TeleportMap = { 0, 1 },
	SilentAimRadius = { 20, 1000 },
	SilentAimChance = { 1, 100 },
	SilentAimShots = { 0, 100 },
	SilentAimHead = { 0, 100 },
	EspBox = { 0, 1 }, EspTracers = { 0, 1 }, EspNames = { 0, 1 }, EspHealth = { 0, 1 }, EspDistance = { 0, 1 }, EspGun = { 0, 1 }, EspBody = { 0, 1 },
	EspRange = { 50, 10000 },
	MenuAlerts = { 0, 1 },
}
local WHOLE = { Vibration = true, PhoneWallpaper = true, FpsCounter = true, MusicWidget = true, MusicLyrics = true, MusicEffect = true, ShiftLockSide = true, ShiftLockAim = true, GunValues = true, MapGrid = true, MapMine = true, MapCrew = true, HudCompass = true, SellHints = true, WaypointColour = true, WaypointIcon = true, TeleportMap = true, SilentAimRadius = true, SilentAimChance = true, SilentAimHead = true, SilentAimShots = true, MenuLook = true, MenuAlerts = true, HudStyle = true, WalkStyle = true, PistolGrip = true, CrosshairImage = true }

function PlayerSettings.Clean(raw: any): { [string]: any }
	local clean = table.clone(PlayerSettings.Defaults)
	if type(raw) ~= "table" then return clean end
	if raw.LookVersion ~= 3 then
		raw = table.clone(raw)
		if raw.LookVersion ~= 2 then raw.MenuLook = nil end
		raw.HudCompass, raw.LookVersion = nil, nil
		if raw.KeyMenu == "N" and raw.KeyDrop == "X" then raw.KeyMenu, raw.KeyDrop = nil, nil end
		if raw.KeyServers == "F3" and raw.KeyInvite == "F4" then raw.KeyServers, raw.KeyInvite = nil, nil end
	end
	if raw.KeyAdmin == "F2" and raw.KeySettings == "F3" and raw.KeyServers == "F4" and raw.KeyInvite == "F6" then
		raw = table.clone(raw)
		raw.KeyAdmin, raw.KeySettings, raw.KeyServers, raw.KeyInvite = nil, nil, nil, nil
	end
	if raw.KeyHandsUp ~= nil and raw.KeyHorn == nil then
		raw = table.clone(raw)
		raw.KeyHorn = raw.KeyHandsUp
		if raw.KeyEmotes == "Y" then raw.KeyEmotes = nil end
	end
	if raw.KeyLookBack == "Q" and raw.KeyIndicateLeft == nil then
		raw = table.clone(raw)
		raw.KeyLookBack = nil
	end
	if type(raw.MusicPhoneX) == "number" and math.abs(raw.MusicPhoneX - 0.18) < 0.001 then
		raw = table.clone(raw)
		raw.MusicPhoneX = nil
	end
	if raw.MusicEq1 == nil and (raw.MusicBass or raw.MusicTreble) then
		raw = table.clone(raw)
		local was = PlayerSettings.MusicEffects[(tonumber(raw.MusicEffect) or 0) + 1]
		if was == "8D" then raw.MusicRound = 1 elseif was == "Hall" then raw.MusicReverb = 0.7 elseif was == "Echo" then raw.MusicEcho = 0.7
		elseif was == "Deep" then raw.MusicPitch = -3 elseif was == "High" then raw.MusicPitch = 3 end
		raw.MusicEq1, raw.MusicEq2, raw.MusicEq5, raw.MusicEq6 = raw.MusicBass, raw.MusicBass, raw.MusicTreble, raw.MusicTreble
	end
	for key, default in PlayerSettings.Defaults do
		local value = raw[key]
		if type(default) == "number" and type(value) == "number" and value == value then
			local range = RANGES[key]
			clean[key] = math.clamp(if WHOLE[key] then math.floor(value) else value, range[1], range[2])
		elseif key == "CrosshairStyle" then
			if table.find(PlayerSettings.CrosshairStyles, value) then clean[key] = value end
		elseif key:sub(1, 3) == "Key" then
			local entry = PlayerSettings.KeyById[key:sub(4)]
			if PlayerSettings.Bindable(value, entry and entry.Mouse) then clean[key] = value end
		elseif key == "MenuPins" then
			if type(value) == "string" and #value <= 520 and value:match("^[%w,;]*$") then clean[key] = value end
		elseif key == "MenuPlan" then
			if type(value) == "string" and #value <= 2000 and utf8.len(value) and not value:find("%c") then clean[key] = value end
		elseif key == "MapShown" then
			if type(value) == "string" and #value <= 4000 and utf8.len(value) and not value:find("%c") then clean[key] = value end
		elseif key == "TipsSeen" then
			if type(value) == "string" and #value <= 100 and value:match("^%a*$") then clean[key] = value end
		elseif key == "MenuRows" then
			clean[key] = MenuRows.Clean(value, PlayerSettings.IsKey)
		elseif key:sub(1, 6) == "Layout" then
			clean[key] = HudSpec.Clean(value)
		elseif key == "PhoneHome" then
			clean[key] = PhoneOrder.Clean(value)
		elseif type(default) == "string" and type(value) == "string" and value:match("^%x%x%x%x%x%x$") then
			clean[key] = value:upper()
		end
	end
	return clean
end


function PlayerSettings.ImageUrl(id: number): string
	return if id > 0 then `rbxthumb://type=Asset&id={id}&w=150&h=150` else ""
end

if RunService:IsClient() then
	local player = Players.LocalPlayer
	local changed = Instance.new("BindableEvent")
	local current = PlayerSettings.Clean(nil)
	local loaded, saving = false, false
	local early: { [string]: any } = {}

	PlayerSettings.Changed = changed.Event

	function PlayerSettings.Get(key: string): any
		return current[key]
	end

	local taken: { [string]: boolean } = {}

	local function Muted(name: string): boolean
		return taken[name] or (#name == 1 and player:GetAttribute("Building") == true)
	end

	function PlayerSettings.Take(names: { [string]: boolean })
		local before = taken
		taken = names
		for _, key in PlayerSettings.Keys do
			local name = current["Key" .. key.Id]
			if before[name] ~= names[name] then changed:Fire() return end
		end
	end
	player:GetAttributeChangedSignal("Building"):Connect(function() changed:Fire() end)



	function PlayerSettings.Key(id: string): Enum.KeyCode
		local name = current["Key" .. id]
		return if MOUSE[name] or Muted(name) then Enum.KeyCode.Unknown else Enum.KeyCode[name]
	end

	local UserInputService = game:GetService("UserInputService")
	function PlayerSettings.Held(id: string): boolean
		if player:GetAttribute("HudEditing") then return false end
		if id == "Aim" and (player:GetAttribute("TouchAim")
			or (not player:GetAttribute("PadDrive") and UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonL2))) then return true end
		local name = current["Key" .. id]
		if MOUSE[name] then return UserInputService:IsMouseButtonPressed(Enum.UserInputType[name]) end
		return UserInputService:IsKeyDown(Enum.KeyCode[name])
	end
	function PlayerSettings.Is(id: string, input: InputObject): boolean
		local name = current["Key" .. id]
		if Muted(name) then return false end
		return if MOUSE[name] then input.UserInputType.Name == name else input.KeyCode.Name == name
	end
	function PlayerSettings.KeyLabel(id: string): string
		return PlayerSettings.KeyText(current["Key" .. id])
	end

	function PlayerSettings.Colour(key: string): Color3
		return Color3.fromHex(current[key])
	end

	function PlayerSettings.Save()
		if saving or not loaded then return end
		saving = true
		task.delay(0.6, function()
			saving = false
			ReplicatedStorage.RemoteEvents.SaveSettings:FireServer(current)
		end)
	end


	function PlayerSettings.Set(key: string, value: any, later: boolean?)
		local nextSettings = table.clone(current)
		nextSettings[key] = value
		nextSettings = PlayerSettings.Clean(nextSettings)
		if nextSettings[key] == current[key] then return end
		current = nextSettings
		if not loaded then early[key] = nextSettings[key] end
		changed:Fire()
		if not later then PlayerSettings.Save() end
	end


	function PlayerSettings.Reset(prefix: string)
		for key, default in PlayerSettings.Defaults do
			if key:sub(1, #prefix) == prefix then PlayerSettings.Set(key, default) end
		end
	end

	local function Load()
		local text = player:GetAttribute("Settings")
		if loaded or type(text) ~= "string" then return end
		local ok, data = pcall(HttpService.JSONDecode, HttpService, text)
		if not ok then return end
		for key, value in early do data[key] = value end
		current, loaded = PlayerSettings.Clean(data), true
		changed:Fire()
		if next(early) then PlayerSettings.Save() end
	end
	player:GetAttributeChangedSignal("Settings"):Connect(Load)
	Load()
end

return PlayerSettings
