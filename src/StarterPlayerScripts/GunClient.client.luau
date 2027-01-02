

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local Remotes = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Weapons"):WaitForChild("Guns")
local ShootRE = Remotes:WaitForChild("GunShootRequest")
local ReloadRE = Remotes:WaitForChild("GunReloadRequest")
local AmmoSelectRE = Remotes:WaitForChild("GunAmmoSelect")
local RackRE = Remotes:WaitForChild("GunRackRequest")
local FiremodeRE = Remotes:WaitForChild("GunSwitchFiremodeRequest")
local RailRE = Remotes:WaitForChild("GunRail")
local HitConfirmRE = Remotes:WaitForChild("GunHitConfirm")

local GunSounds = require(ReplicatedStorage:WaitForChild("GunSounds"))
local RecoilPatterns = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("RecoilPatterns"))
local GunFX = require(ReplicatedStorage:WaitForChild("GunFX"))
local GunCrosshair = require(ReplicatedStorage:WaitForChild("GunCrosshair"))
local GunSpread = require(ReplicatedStorage:WaitForChild("GunSpread"))
local TurretPose = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TurretPose"))
local GunMods = require(ReplicatedStorage:WaitForChild("GunMods"))
local PromptKey = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PromptKey"))
local RailKey = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("RailKey"))
local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local TouchTray = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TouchTray"))
local CarExit = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CarExit"))
local HitTick = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HitTick"))
local FeedbackSounds = ReplicatedStorage:WaitForChild("GunFeedbackSounds")

local GunContext = ReplicatedStorage:WaitForChild("Inputs"):WaitForChild("GunContext")
local ReloadAction = GunContext:WaitForChild("Reload")
local RackAction = GunContext:WaitForChild("Rack")
local FiremodeAction = GunContext:WaitForChild("SwitchFiremode")
local UnloadAction = GunContext:WaitForChild("Unload")
local UnloadRE = Remotes:WaitForChild("GunUnloadRequest")
local AmmoTypes = require(ReplicatedStorage:WaitForChild("AmmoTypes"))
local ShellLoad = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ShellLoad"))
local BarrelWear = require(ReplicatedStorage:WaitForChild("BarrelWear"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local HeavyArmour = require(ReplicatedStorage:WaitForChild("HeavyArmour"))
local GunTiming = require(ReplicatedStorage:WaitForChild("GunTiming"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local FireAction = GunContext:WaitForChild("Fire")

local AIM_RANGE = 1000

local Equipped = nil
local ShotIds = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New()

local function PlayFeedback(folderName: string)
	local folder = FeedbackSounds:FindFirstChild(folderName)
	local sound = folder and folder:FindFirstChildWhichIsA("Sound")
	if sound then SoundService:PlayLocalSound(sound) end
end
task.spawn(function()
	local folder = FeedbackSounds:WaitForChild("Hitmarker")
	HitTick.Ready(folder:FindFirstChildWhichIsA("Sound") or folder.ChildAdded:Wait())
end)


local GUN_ICONS = {
	Fire = "rbxassetid://79411686154621", Aim = "rbxassetid://129175953837512", Reload = "rbxassetid://131435484791430",
	Semi = "rbxassetid://71297796594896", Auto = "rbxassetid://109580581247521",
}
local ModeIcon: ImageLabel? = nil
local function ShowFiremode(firemode: string?)
	if ModeIcon then ModeIcon.Image = if firemode == "Semi" or firemode == nil then GUN_ICONS.Semi else GUN_ICONS.Auto end
end


local RailButton: GuiButton? = nil
local RailPaint: ((on: boolean, laser: boolean) -> ())? = nil
local function ShowRail()
	if not (RailButton and RailPaint) then return end
	local rail = if Equipped then GunMods.FittedBySlot(Equipped.Tool).Rail else nil
	local sample = HudLayout.Sample("Light")
	TouchTray.Set("Light", RailButton, (rail ~= nil or sample) and HudLayout.On("Light"))
	if rail then RailPaint(not Equipped.Tool:GetAttribute("RailOff"), rail:find("Laser") ~= nil)
	elseif sample then RailPaint(false, false) end
end
local railClick = Instance.new("Sound")
railClick.Name = "RailSwitch"
railClick.SoundId, railClick.Volume = "rbxassetid://376178316", 0.3
railClick.Parent = SoundService
local RAIL_GAP = 0.2
local railAt = 0
local function ToggleRail()
	local gun = Equipped
	if not gun or os.clock() - railAt < RAIL_GAP or not GunMods.FittedBySlot(gun.Tool).Rail then return end
	railAt = os.clock()
	local off = not gun.Tool:GetAttribute("RailOff")
	gun.Tool:SetAttribute("RailOff", if off then true else nil)
	RailRE:FireServer(gun.Tool, off)
	railClick.PlaybackSpeed = if off then 1.35 else 1.6
	railClick:Play()
end


local function ShowGunButtons()
	local gui = LocalPlayer.PlayerGui:FindFirstChild("GunButtons")
	if not gui then return end
	local editing = HudLayout.Editing()
	local visible = if editing then editing == "Gun" else Equipped ~= nil and not LocalPlayer:GetAttribute("HudCovered")
	local wanted = visible and UserInputService.PreferredInput == Enum.PreferredInput.Touch
	gui:SetAttribute("Wanted", wanted)
	gui.Enabled = wanted
end
HudLayout.EditChanged:Connect(ShowGunButtons)
LocalPlayer:GetAttributeChangedSignal("HudCovered"):Connect(function()
	if Equipped then Equipped.Triggered = false end
	ShowGunButtons()
end)

local function SetGunUi(visible: boolean)
	ShowGunButtons()
	GunContext.Enabled = visible
	GunCrosshair.Show(visible)
	if not visible then LocalPlayer:SetAttribute("TouchAim", nil) end
end


task.spawn(function()
	local remote = Remotes:WaitForChild("GunInput")
	local function Tell() remote:FireServer(UserInputService.PreferredInput.Name) end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(Tell)
	Tell()
end)


local function SkipOwnVehicle(params: RaycastParams)
	local vehicle = LocalPlayer.Character and GunSpread.Vehicle(LocalPlayer.Character)
	if vehicle then params:AddToFilter(vehicle) end
end



local ASSIST_PX = { [Enum.PreferredInput.Touch] = 70, [Enum.PreferredInput.Gamepad] = 50 }
local function Assisted(screenPoint: Vector2, preferred: Enum.PreferredInput, ignore: { Instance }): Vector3?
	local reach = ASSIST_PX[preferred]
	if not reach then return nil end
	local useScreen = preferred == Enum.PreferredInput.Touch and GunCrosshair.ScreenPosition ~= nil and not GunCrosshair.TouchCentred()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local riders = if LocalPlayer.Character then GunSpread.Riders(LocalPlayer.Character) else {}
	params:AddToFilter(riders)
	SkipOwnVehicle(params)
	params.CollisionGroup = "Bullet"
	local origin = Camera.CFrame.Position
	local function InView(part: BasePart): boolean
		for _ = 1, 8 do
			local hit = workspace:Raycast(origin, part.Position - origin, params)
			if not hit or hit.Instance:IsDescendantOf(part.Parent) then return true end
			if not GunFX.BulletPasses(hit.Instance) then return false end
			params:AddToFilter(hit.Instance)
		end
		return false
	end
	local best, bestDistance = nil, reach
	for _, other in Players:GetPlayers() do
		local character = other ~= LocalPlayer and other.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 or table.find(riders, character) or character:GetAttribute("NewPlayerShield") then continue end
		for _, name in { "Head", "Torso", "UpperTorso" } do
			local part = character:FindFirstChild(name)
			if not part then continue end

			local point, onScreen = Camera:WorldToViewportPoint(part.Position)
			if useScreen then point = Camera:WorldToScreenPoint(part.Position) end
			local gap = (Vector2.new(point.X, point.Y) - screenPoint).Magnitude
			if onScreen and point.Z < AIM_RANGE and gap < bestDistance and InView(part) then
				best, bestDistance = part, gap
			end
		end
	end
	if not best then return nil end

	local ray = if useScreen then Camera:ScreenPointToRay(screenPoint.X, screenPoint.Y) else Camera:ViewportPointToRay(screenPoint.X, screenPoint.Y)
	local along = ray.Origin + ray.Direction * math.max((best.Position - ray.Origin):Dot(ray.Direction), 0)
	local at, half = best.CFrame:PointToObjectSpace(along), best.Size * 0.45
	at = Vector3.new(math.clamp(at.X, -half.X, half.X), math.clamp(at.Y, -half.Y, half.Y), math.clamp(at.Z, -half.Z, half.Z))
	return best.CFrame * at - ray.Direction * half.Z
end


local function StaffAim(screenPoint: Vector2, touchTap: boolean, ignore: { Instance }): Vector3?
	local staff = LocalPlayer:GetAttribute("AdminSilentAim") and LocalPlayer.PlayerGui:FindFirstChild("AdminClient")
	local pick = staff and staff:FindFirstChild("SilentAim")
	return if pick then (require(pick) :: any)(screenPoint, touchTap, ignore, Equipped and Equipped.Settings) else nil
end



local function GetAimPoint(ignore: { Instance }): (Vector3, boolean)
	local screenPoint
	local preferred = UserInputService.PreferredInput
	local touchTap = preferred == Enum.PreferredInput.Touch and GunCrosshair.ScreenPosition ~= nil and not GunCrosshair.TouchCentred()
	if preferred == Enum.PreferredInput.KeyboardAndMouse then


		screenPoint = if GunCrosshair.DownSights() then GunCrosshair.Middle()
			else GunCrosshair.MousePoint() + GunCrosshair.Offset()
	elseif touchTap then
		screenPoint = GunCrosshair.ScreenPosition
	else
		screenPoint = GunCrosshair.Middle()
	end
	local picked = StaffAim(screenPoint, touchTap, ignore)
	if picked then return picked, true end
	local assisted = not LocalPlayer:GetAttribute("AdminSilentAim") and Assisted(screenPoint, preferred, ignore)
	if assisted then return assisted, false end

	local ray = if touchTap
		then Camera:ScreenPointToRay(screenPoint.X, screenPoint.Y)
		else Camera:ViewportPointToRay(screenPoint.X, screenPoint.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	if LocalPlayer.Character then params:AddToFilter(GunSpread.Riders(LocalPlayer.Character)) end
	SkipOwnVehicle(params)


	params.CollisionGroup = "Bullet"
	local result
	for _ = 1, 12 do
		result = workspace:Raycast(ray.Origin, ray.Direction * AIM_RANGE, params)
		if not result or not GunFX.BulletPasses(result.Instance) then break end
		params:AddToFilter(result.Instance)
	end
	return result and result.Position or ray.Origin + ray.Direction * AIM_RANGE, false
end


local Recoil = { PitchVelocity = 0, YawVelocity = 0, Owed = 0, LastShot = 0, Streak = 0 }

local MAX_GROWTH = 0.8
local STREAK_GAP = 0.35
local KICK_SPEED = 16
local KICK_SCALE = 1.08
local SIDE_SCALE = 0.55
local RECOVERY_DELAY = 0.12
local RECOVERY_SHARE = 0.3
local ADS_RECOIL = 1.2
local CROUCH_RECOIL = 0.85





local CHEAP_JITTER, DEAR_JITTER = 0.15, 0.03
local CHEAP_WANDER = 0.15
local CHEAP_KICK, DEAR_KICK = 1, 0.75
local patternSeeds = {}
local function PatternSeed(name: string): number
	local seed = patternSeeds[name]
	if not seed then
		seed = 0
		for i = 1, #name do seed = (seed * 31 + string.byte(name, i)) % 1000 end
		seed = seed / 7.3
		patternSeeds[name] = seed
	end
	return seed
end


local function PatternSide(name: string, n: number): number
	local seed = PatternSeed(name)
	local straight = 2 + math.floor(seed) % 3
	local into = math.clamp((n - straight) / 3, 0, 1)
	local lean = math.clamp(math.noise(seed, 0.5) * 3, -1, 1) * 0.6
	local sway = math.noise(n * (0.15 + (seed % 1) * 0.2), seed) * 2.2
	return math.clamp(lean + sway, -1, 1) * into
end

local function Path(name: string, n: number, q: number): (number, number)
	local wander = CHEAP_WANDER * (1 - q)
	local right, climb = RecoilPatterns.At(name, n + 1)
	local side = if right then -right else PatternSide((string.split(name, " - "))[1], n)
	return side * (1 - wander) + (math.random() * 2 - 1) * wander, climb or 1
end
local function Jitter(q: number): number
	return 1 + (math.random() * 2 - 1) * (CHEAP_JITTER + (DEAR_JITTER - CHEAP_JITTER) * q)
end



local FAST_RECOIL = 3
local HEAVY_UP, HEAVY_SIDE = 2.2, 1.2
local AMMO_RECOIL = { HP = 1.28, AP = 1.12 }
local function ApplyRecoil(settings, firemode: string, tool: Tool, shotId: number)
	local gunName, q = tool:GetAttribute("SaveId") or tool.Name, GunMods.Quality(tool)
	local base = settings.BaseCameraRecoil
	if not base or LocalPlayer:GetAttribute("AdminNoRecoil") then return end
	local mult = (settings[firemode .. "RecoilChange"] or 1) * (CHEAP_KICK + (DEAR_KICK - CHEAP_KICK) * q)
	local character = LocalPlayer.Character
	local firstPerson = (Camera.CFrame.Position - Camera.Focus.Position).Magnitude < 1.5
	local aiming = character ~= nil and character:GetAttribute("GunADS") == true
	if aiming then mult *= ADS_RECOIL end
	if character and character:GetAttribute("Crouching") then mult *= CROUCH_RECOIL end
	mult *= GunSpread.VehicleRecoil(character)
	if GunSpread.UnderFire(character) then mult *= GunSpread.UNDER_FIRE_RECOIL end
	if character then mult /= character:GetAttribute("SkillControl") or 1 end
	mult *= AMMO_RECOIL[AmmoTypes.Loaded(tool)] or 1
	Recoil.Streak = if os.clock() - Recoil.LastShot < STREAK_GAP then Recoil.Streak + 1 else 0
	mult *= 1 + math.min(Recoil.Streak * (settings.RecoilGrowth or 0.05), MAX_GROWTH)
	if Recoil.Streak == 0 then mult *= settings.FirstShotKick or 1 end
	if firstPerson or aiming then
		mult *= 1 + (FAST_RECOIL - 1) * GunSpread.FastKick(settings, settings.FireRates and settings.FireRates[firemode] or 0)
	end
	local heavy = GunSpread.HeavyKick(settings)
	local upKick = (base.CameraRecoilUp[1] + base.CameraRecoilUp[2]) / 2
	local sideKick = math.max(math.abs(base.CameraRecoilRight[1]), math.abs(base.CameraRecoilRight[2]))
	upKick *= 1 + (HEAVY_UP - 1) * heavy
	sideKick *= 1 + (HEAVY_SIDE - 1) * heavy
	local side, climb = Path(gunName, Recoil.Streak, q)
	local up = math.rad(upKick * mult * climb * Jitter(q) / 1000)
	local right = math.rad(sideKick * mult * side * Jitter(q) / 1000)
	Recoil.PitchVelocity += up * KICK_SCALE * KICK_SPEED
	Recoil.YawVelocity += (right * KICK_SCALE * SIDE_SCALE + math.rad(GunSpread.Twitch((tool:GetAttribute("SpreadSeed") or 0) + shotId))) * KICK_SPEED
	Recoil.LastShot = os.clock()
end

RunService:BindToRenderStep("GunRecoil", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local decay = math.exp(-dt * KICK_SPEED)

	local step = (1 - decay) / KICK_SPEED
	local pitch, yaw = Recoil.PitchVelocity * step, Recoil.YawVelocity * step
	Recoil.PitchVelocity *= decay
	Recoil.YawVelocity *= decay
	Recoil.Owed += pitch * RECOVERY_SHARE
	if os.clock() - Recoil.LastShot > RECOVERY_DELAY and Recoil.Owed > 0 then
		local back = Recoil.Owed * math.min(dt * 6, 1)
		Recoil.Owed -= back
		pitch -= back
	end
	if math.abs(pitch) > 1e-5 or math.abs(yaw) > 1e-5 then
		Camera.CFrame *= CFrame.Angles(pitch, yaw, 0)
	end
end)



local function Bashing(character: Model?): boolean
	return character ~= nil and (character:GetAttribute("BashUntil") or 0) > workspace:GetServerTimeNow()
end



local function HandsFull(): boolean
	local character = LocalPlayer.Character
	if character and character:GetAttribute("Carrying") then
		local key = if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "Y" else PlayerSettings.KeyLabel("Drop")
		GunCrosshair.Hint(if UIStyle.Touch() then "Drop player" else `Drop player ({key})`)
		return true
	end
	return Bashing(character)
end

local function Rack(gun)
	if not gun or gun.Reloading or HandsFull() then return end
	gun.Reloading = true
	ShellLoad.Forget(gun.Count)
	RackRE:FireServer(gun.Tool)
	local seconds = GunTiming.Load(LocalPlayer, GunTiming.RACK)
	gun.Tool:SetAttribute("LocalRackEnd", workspace:GetServerTimeNow() + seconds)
	task.wait(seconds)


	local ammo, giveUp = gun.Tool:FindFirstChild("Ammo"), os.clock() + 0.6
	while Equipped == gun and gun.Tool:GetAttribute("Chambered") ~= true and ammo and ammo.Value > 0 and os.clock() < giveUp do task.wait() end
	gun.Reloading = false
end



local function AutoRack(gun)
	task.wait(0.25)
	local ammo = gun.Tool:FindFirstChild("Ammo")
	local giveUp = os.clock() + 1
	while Equipped == gun and not gun.Reloading and ammo and ammo.Value < 1 and os.clock() < giveUp do task.wait() end
	if Equipped == gun and not gun.Reloading and ammo and ammo.Value > 0 and (gun.Tool:GetAttribute("Chambered") ~= true and not GunTiming.NoChamber(gun.Tool)) then
		Rack(gun)
	end
end



local function LoadShells(gun, count: number, spare: number)
	gun.StopLoading = false
	local shell = GunTiming.Reload(LocalPlayer, AmmoTypes.SHELL_TIME)
	gun.Tool:SetAttribute("ReloadSeconds", shell)
	local ammo = gun.Tool:FindFirstChild("Ammo")
	local finish = workspace:GetServerTimeNow()
	for index = 1, count do
		gun.Tool:SetAttribute("LocalShellsLeft", count - index + 1)
		finish = GunTiming.NextShell(finish, workspace:GetServerTimeNow(), shell)
		gun.Tool:SetAttribute("LocalReloadEnd", finish)
		task.wait(finish - workspace:GetServerTimeNow())
		if Equipped ~= gun then break end
		ShellLoad.Add(gun.Count, if ammo then ammo.Value else 0, os.clock(), 1)
		ShellLoad.Add(gun.Spare, spare, os.clock(), -1)
		if gun.StopLoading then break end
	end
end



local function SwapRounds(gun, variant: string, rounds: number)
	gun.Wanted = variant
	AmmoSelectRE:FireServer(gun.Tool, variant)
	if variant == AmmoTypes.Loaded(gun.Tool) then return end
	gun.StopLoading = true
	gun.Tool:SetAttribute("LocalShellsLeft", 1)
	while gun.Reloading and Equipped == gun do task.wait() end
	if Equipped ~= gun or gun.Wanted ~= variant then return end
	gun.Reloading = true
	local count, infinite = math.min(gun.Settings.MagSize, rounds), AmmoTypes.Infinite(gun.Tool)
	if AmmoTypes.ShellFed(gun.Tool) and not infinite then
		LoadShells(gun, count, rounds)
		ShellLoad.Forget(gun.Count)
		ShellLoad.Forget(gun.Spare)
	else
		local seconds = GunTiming.Reload(LocalPlayer, if infinite then gun.Settings.ReloadTime else AmmoTypes.LoadTime(gun.Tool, count, gun.Settings.ReloadTime))
		gun.Tool:SetAttribute("ReloadSeconds", seconds)
		gun.Tool:SetAttribute("LocalReloadEnd", workspace:GetServerTimeNow() + seconds)
		task.wait(seconds)
	end
	gun.Reloading = false
end

local function Reload()
	local gun = Equipped
	if not gun or gun.Reloading then return end

	if LocalPlayer.Character and LocalPlayer.Character:GetAttribute("GunLoweredLocal") then return end
	local ammo, reserve = gun.Tool:FindFirstChild("Ammo"), gun.Tool:FindFirstChild("ReserveAmmo")
	if ammo and ammo.Value > 0 and (gun.Tool:GetAttribute("Chambered") ~= true and not GunTiming.NoChamber(gun.Tool)) then
		Rack(gun)
		return
	end
	if not ammo or not reserve then return end
	local left = ShellLoad.Left(gun.Count, ammo.Value, os.clock())
	if left >= gun.Settings.MagSize then return end

	local kind = AmmoTypes.Loaded(gun.Tool)
	local any = left + reserve.Value <= 0 or not AmmoTypes.Fits(gun.Tool, kind)
	local breaks = AmmoTypes.BreakOpen(gun.Tool)
	local loose = 0
	for _, entry in AmmoTypes.Carried(gun.Tool, { LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character }) do
		if any or entry[1] == kind or entry[1] == gun.Tool:GetAttribute("AmmoChoice") then loose += entry[2] end
	end
	local spare = ShellLoad.Left(gun.Spare, reserve.Value + loose, os.clock())
	local infinite = AmmoTypes.Infinite(gun.Tool)
	if spare <= 0 and not infinite then return end
	if HandsFull() then return end
	gun.Reloading = true
	ReloadRE:FireServer(gun.Tool)
	local room = gun.Settings.MagSize - left
	local count = if infinite then room else math.min(room, spare)
	if AmmoTypes.ShellFed(gun.Tool) then
		LoadShells(gun, count, spare)
		gun.Reloading = false
		AutoRack(gun)
		return
	end
	local seconds = GunTiming.Reload(LocalPlayer, AmmoTypes.LoadTime(gun.Tool, count, gun.Settings.ReloadTime))
	gun.Tool:SetAttribute("ReloadSeconds", seconds)
	if breaks then gun.Tool:SetAttribute("LocalKept", left) end
	gun.Tool:SetAttribute("LocalReloadEnd", workspace:GetServerTimeNow() + seconds)
	task.wait(seconds)
	ShellLoad.Add(gun.Count, left, os.clock(), count)
	ShellLoad.Add(gun.Spare, spare, os.clock(), -count)
	if breaks then gun.Tool:SetAttribute("LocalKept", nil) end
	gun.Reloading = false
	AutoRack(gun)
end



local EMPTY_PAUSE, EMPTY_SHOT = 0.25, 1.5
local function WatchEmpty(gun)
	local ammo = gun.Tool:FindFirstChild("Ammo")
	if not ammo then return end
	local watch
	watch = ammo:GetPropertyChangedSignal("Value"):Connect(function()
		if Equipped ~= gun then watch:Disconnect() return end
		if ammo.Value > 0 or os.clock() - (gun.FiredAt or -math.huge) > EMPTY_SHOT then return end
		task.wait(EMPTY_PAUSE)
		if Equipped == gun and ammo.Value <= 0 then Reload() end
	end)
end

local function FireOnce(gun): boolean
	local tool = gun.Tool
	local ammo = tool:FindFirstChild("Ammo")
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if gun.Reloading and AmmoTypes.ShellFed(tool) and ammo and ammo.Value > 0 then

		gun.StopLoading = true
		tool:SetAttribute("LocalShellsLeft", 1)
		ReloadRE:FireServer(tool, "Stop")
	end
	if not tool.Enabled or gun.Reloading or not humanoid or humanoid.Health <= 0 or Bashing(character) then return false end

	local ammoMenu = LocalPlayer.PlayerGui:FindFirstChild("AmmoMenu")
	if ammoMenu and ammoMenu.Enabled then return false end

	if not ammo or ammo.Value <= 0 then
		local empty = tool:FindFirstChild("Sounds") and tool.Sounds:FindFirstChild("EmptyMagazine")
		if empty then empty:Play() end
		task.spawn(Reload)
		return false
	end
	if not AmmoTypes.Fits(tool, AmmoTypes.Loaded(tool)) then

		local empty = tool:FindFirstChild("Sounds") and tool.Sounds:FindFirstChild("EmptyMagazine")
		if empty then empty:Play() end
		if #AmmoTypes.Carried(tool, { LocalPlayer:FindFirstChildOfClass("Backpack"), character }) > 0 then
			task.spawn(Reload)
		else
			GunCrosshair.Hint("Needs a titanium barrel")
		end
		return false
	end
	if BarrelWear.Broken(tool) then
		local empty = tool:FindFirstChild("Sounds") and tool.Sounds:FindFirstChild("EmptyMagazine")
		if empty then empty:Play() end
		GunCrosshair.Hint(if BarrelWear.Gone(tool) then "Broken" else "Barrel broken")
		return false
	end
	if (tool:GetAttribute("Chambered") ~= true and not GunTiming.NoChamber(tool)) then

		local empty = tool:FindFirstChild("Sounds") and tool.Sounds:FindFirstChild("EmptyMagazine")
		if empty then empty:Play() end
		task.spawn(Rack, gun)
		return false
	end



	local sprint = tool:GetAttribute("LocalSprint")
	if type(sprint) == "number" and sprint > 0.3 then
		tool:SetAttribute("LocalRaise", os.clock())
		character:SetAttribute("LocalShot", os.clock())
		local deadline = os.clock() + 0.4
		repeat
			RunService.RenderStepped:Wait()
		until (tool:GetAttribute("LocalSprint") or 0) <= 0.3 or os.clock() > deadline
		if Equipped ~= gun or not GunSpread.Holds(character, tool) or humanoid.Health <= 0 then return false end
	end

	local aimPoint, locked = GetAimPoint({ character, Camera, workspace:FindFirstChild("Temp"), workspace:FindFirstChild("GunFX") })
	local head = character:FindFirstChild("Head")
	if head and not locked then aimPoint = TurretPose.Aim(character, head.Position, aimPoint) end
	if head and (GunSpread.ThroughOwnBody(character, head.Position, aimPoint) or not GunSpread.OutOfWindow(character, aimPoint - head.Position)) then return false end
	local shotId = (ShotIds[tool] or 0) + 1
	ShotIds[tool] = shotId
	local spread = GunSpread.Shoot(gun.Bloom, gun.Spread, os.clock(), character)
	if locked then spread = 0 end
	ShootRE:FireServer(tool, aimPoint, shotId, locked)

	tool:SetAttribute("LocalShot", (tool:GetAttribute("LocalShot") or 0) + 1)
	character:SetAttribute("LocalShot", os.clock())


	if not gun.Left or ammo.Value > gun.SeenAmmo or os.clock() - gun.FiredAt > 1 then gun.Left = ammo.Value end
	gun.Left, gun.SeenAmmo, gun.FiredAt = math.max(gun.Left - 1, 0), ammo.Value, os.clock()
	ShellLoad.Add(gun.Count, ammo.Value, os.clock(), -1)
	GunSounds.PlayShot(tool, false, { Gap = gun.Gap, Left = gun.Left, Size = gun.Settings.MagSize })
	ApplyRecoil(gun.Settings, gun.Firemode, gun.Tool, shotId)



	local head = character:FindFirstChild("Head")
	if head and GunFX.MuzzleCFrame(tool) then
		local from = head.Position
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character, Camera, workspace:FindFirstChild("Temp"), workspace:FindFirstChild("GunFX") }
		params:AddToFilter(GunSpread.Riders(character))
		SkipOwnVehicle(params)
		params.CollisionGroup = "Bullet"
		local seed = (tool:GetAttribute("SpreadSeed") or 0) + shotId
		local hits, bounces = {}, {}
		local function Cast(start, direction)
			local result
			for _ = 1, 8 do
				result = workspace:Raycast(start, direction, params)
				if not result or not GunFX.BulletPasses(result.Instance) then break end
				params:AddToFilter(result.Instance)
			end
			return result
		end
		local bounceOff = tool:GetAttribute("LoadedAmmo") ~= "EXP"

		local pellets = if AmmoTypes.Of(tool) == "Flare" then 0 else gun.Settings.Pellets or 1
		local loaded = AmmoTypes.Loaded(tool)
		local range = AmmoTypes.Reach(tool, loaded, gun.Settings.MaxRange or 500)
		local fall = if locked then nil else GunSpread.Fall(gun.Settings, loaded)
		for pellet = 1, pellets do
			local way = GunSpread.Direction((aimPoint - from).Unit, spread, seed, pellet)
			local result, finish, direction = GunSpread.Fly(from, way, range, fall, Cast)
			table.insert(hits, finish)

			local person = result and result.Instance.Parent and result.Instance.Parent:FindFirstChildOfClass("Humanoid")
			local bounce = bounceOff and result and not person and GunSpread.Ricochet(direction, result)
			local left = if bounce then range - (result.Position - from).Magnitude else 0
			if bounce and left > 5 then
				local start = result.Position + result.Normal * 0.05
				local second = Cast(start, bounce * left)
				table.insert(bounces, { start, if second then second.Position else start + bounce * left })
			end
		end
		GunFX.Shot(tool, hits, bounces, fall)
	end
	GunCrosshair.Kick()
	if GunTiming.Cycle(tool) then

		task.delay(GunTiming.LEVER_DELAY, function()
			if Equipped == gun then tool:SetAttribute("LocalRackEnd", workspace:GetServerTimeNow() + GunTiming.RACK) end
		end)
	end
	return true
end



local QUEUE_WINDOW = 0.15
local function CanSpin(gun): boolean
	local ammo = gun.Tool:FindFirstChild("Ammo")
	return not gun.Reloading and ammo ~= nil and ammo.Value > 0 and not BarrelWear.Broken(gun.Tool)
end


local function SpinUp(gun)
	if not gun.Tool:GetAttribute("SpinUp") then return end
	while gun.Triggered and Equipped == gun and CanSpin(gun) and (gun.Spin or 0) < 1 do RunService.Heartbeat:Wait() end
end


local LOADED_WAIT, SERVER_WAIT = 1.5, 0.3
local function HeldThroughReload(gun): boolean
	if not gun.Reloading then return false end
	local tool, mode = gun.Tool, gun.Firemode
	local ammo = tool:FindFirstChild("Ammo")
	local function Chambered() return tool:GetAttribute("Chambered") == true or GunTiming.NoChamber(tool) end
	local had, wasChambered, idle = if ammo then ammo.Value else 0, Chambered(), nil
	while gun.Triggered and Equipped == gun and gun.Firemode == mode do
		if gun.Reloading then
			idle = nil
		else
			idle = idle or os.clock()
			local told = ammo and (ammo.Value > had or not wasChambered or os.clock() - idle > SERVER_WAIT)
			if told and ammo.Value > 0 and Chambered() then
				SpinUp(gun)
				return gun.Triggered and Equipped == gun and not GunCrosshair.Pointing()
			end
			if os.clock() - idle > LOADED_WAIT then return false end
		end
		RunService.Heartbeat:Wait()
	end
	return false
end
local function StartFiring()
	local gun = Equipped
	if not gun or GunCrosshair.Pointing() then return end
	gun.Triggered = true


	local now = os.clock()
	if now - (gun.PressedAt or 0) < 0.06 then return end
	gun.PressedAt = now
	if gun.Firing then return end
	gun.Firing = true

	if gun.Tool:GetAttribute("SpinUp") then
		SpinUp(gun)
		if not gun.Triggered or Equipped ~= gun then gun.Firing = false return end
	end

	local settings = gun.Settings
	local firemode = gun.Firemode
	local interval = GunTiming.ShotGap(LocalPlayer, settings, firemode) or 60 / 400
	if LocalPlayer:GetAttribute("AdminFullAuto") then firemode = "Auto" end
	gun.NextShot = gun.NextShot or 0
	gun.Gap = interval

	local function WaitUntil(t: number): boolean
		while os.clock() < t do
			RunService.Heartbeat:Wait()
			if Equipped ~= gun then return false end
		end
		return true
	end

	if firemode == "Auto" then
		while gun.Triggered and Equipped == gun do
			local now = os.clock()
			if now >= gun.NextShot then
				local fired = 0


				gun.NextShot = math.max(gun.NextShot, now - math.min(interval * 0.95, 1 / 30))
				while now >= gun.NextShot and fired < 3 do
					if not FireOnce(gun) then
						if not HeldThroughReload(gun) then gun.Triggered = false end
						break
					end
					gun.NextShot += interval
					fired += 1
				end
			end
			RunService.Heartbeat:Wait()
		end
	elseif firemode == "Burst" then
		if gun.NextShot - os.clock() < QUEUE_WINDOW and WaitUntil(gun.NextShot) then
			for _ = 1, settings.BurstCount or 3 do
				if Equipped ~= gun or not FireOnce(gun) then break end
				gun.NextShot = os.clock() + interval
				if not WaitUntil(gun.NextShot) then break end
			end
			gun.NextShot = os.clock() + (settings.WaitBetweenBursts or 0.1)
		end
	else
		if gun.NextShot - os.clock() < QUEUE_WINDOW and WaitUntil(gun.NextShot) then
			FireOnce(gun)
			gun.NextShot = os.clock() + interval
		end
	end
	gun.Firing = false
end


local function OnEquipped(tool: Tool, refit: boolean?)
	if Equipped and Equipped.Tool == tool and not refit then return end
	if not GunSpread.Holds(LocalPlayer.Character, tool) then return end
	local settings = GunMods.For(tool)
	if not settings then return end
	local firemodeValue = tool:FindFirstChild("Firemode")
	Equipped = {
		Tool = tool,
		Settings = settings,
		Firemode = (firemodeValue and firemodeValue.Value ~= "" and firemodeValue.Value) or settings.StartingFiremode or "Semi",
		Firing = false,
		Triggered = false,
		Reloading = false,
		Count = {},
		Spare = {},
		Spread = GunSpread.Profile(settings),
		Bloom = {},
	}
	SetGunUi(true)
	ShowFiremode(Equipped.Firemode)
	ShowRail()


	local gun = Equipped
	if not refit and tool:GetAttribute("Chambered") == true and not GunTiming.NoChamber(tool) then
		gun.Reloading = true
		local draw = GunTiming.RACK + HeavyArmour.DrawDelay(LocalPlayer.Character)
		task.defer(function()
			if Equipped == gun then tool:SetAttribute("LocalRackEnd", workspace:GetServerTimeNow() + draw) end
		end)
		task.delay(draw, function()
			if Equipped == gun then gun.Reloading = false end
		end)
	end
	task.spawn(AutoRack, gun)
	WatchEmpty(gun)
	GunSounds.Ready(tool)
end

local function OnUnequipped(tool: Tool)
	if not Equipped or Equipped.Tool ~= tool then return end
	Equipped.Triggered = false
	Equipped = nil

	tool:SetAttribute("LocalReloadEnd", nil)
	tool:SetAttribute("LocalRackEnd", nil)
	SetGunUi(false)
end

local WatchedTools = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New()
local OnStick = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("OnStick"))
local function WatchTool(tool: Instance)
	if not tool:IsA("Tool") or not tool:HasTag("Gun") or WatchedTools[tool] then return end
	WatchedTools[tool] = true
	if PlayerSettings.Get("KeyFire") ~= "MouseButton1" and UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then tool.ManualActivationOnly = true end
	tool.Equipped:Connect(function() OnEquipped(tool) end)

	tool:GetAttributeChangedSignal("Mods"):Connect(function()
		if Equipped and Equipped.Tool == tool then OnEquipped(tool, true) end
	end)
	tool:GetAttributeChangedSignal("RailOff"):Connect(function()
		if Equipped and Equipped.Tool == tool then ShowRail() end
	end)
	tool.Unequipped:Connect(function() OnUnequipped(tool) end)
	tool.Activated:Connect(function()
		if not Equipped or Equipped.Tool ~= tool or OnStick() then return end
		if UserInputService.PreferredInput == Enum.PreferredInput.Touch then GunCrosshair.Tap(GunCrosshair.LastTouch) end
		task.spawn(StartFiring)
	end)
	tool.Deactivated:Connect(function()
		if Equipped and Equipped.Tool == tool then Equipped.Triggered = false end
	end)
	if tool.Parent == LocalPlayer.Character then OnEquipped(tool) end
end

local function WatchContainer(container: Instance)
	for _, child in container:GetChildren() do WatchTool(child) end
	container.ChildAdded:Connect(WatchTool)
end


local function WatchMount(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 20) :: Humanoid?
	if not humanoid then return end
	local mounted: Tool? = nil
	local function Check()
		local now = GunSpread.Mounted(character)
		if now == mounted then return end
		if mounted then OnUnequipped(mounted) end
		mounted = now
		if mounted then OnEquipped(mounted) end
	end
	humanoid:GetPropertyChangedSignal("SeatPart"):Connect(Check)
	Check()
end

local function OnCharacterAdded(character: Model)
	Equipped = nil
	SetGunUi(false)
	task.spawn(WatchMount, character)
	WatchContainer(character)
	WatchContainer(LocalPlayer:WaitForChild("Backpack"))
end



local SLOW_GAP = 0.4
RunService.RenderStepped:Connect(function()
	local gun = Equipped
	if not gun then return end
	local now = os.clock()
	GunCrosshair.SetSpread(GunSpread.Current(gun.Bloom, gun.Spread, now, LocalPlayer.Character))
	local cycling = (gun.Gap or 0) >= SLOW_GAP and (gun.NextShot or 0) > now
	local spinning = gun.Firing and gun.Tool:GetAttribute("SpinUp") and (gun.Spin or 0) < 1
	GunCrosshair.SetReady(not (cycling or spinning or gun.Reloading))
end)



local function KeyboardBinding(action: Instance): InputBinding?
	for _, binding in action:GetChildren() do
		if binding:IsA("InputBinding") and binding.Name ~= "TouchBinding" and not (binding.KeyCode.Name:match("^Button") or binding.KeyCode.Name:match("^DPad")) then
			return binding
		end
	end
	return nil
end
local keyBindings = {
	Reload = KeyboardBinding(ReloadAction), Rack = KeyboardBinding(RackAction),
	FireMode = KeyboardBinding(FiremodeAction), Unload = KeyboardBinding(UnloadAction),
}


local function MouseFires(): boolean
	return PlayerSettings.Get("KeyFire") == "MouseButton1"
end
local function ApplyKeys()
	for id, binding in keyBindings do binding.KeyCode = PlayerSettings.Key(id) end
	for tool in WatchedTools do
		if tool.Parent then tool.ManualActivationOnly = not MouseFires() and UserInputService.PreferredInput ~= Enum.PreferredInput.Touch end
	end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(ApplyKeys)

local function Ours(): boolean
	return not MouseFires() or (Equipped ~= nil and Equipped.Tool:HasTag("MountedGun"))
end
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not Ours() or not PlayerSettings.Is("Fire", input) then return end
	if Equipped then task.spawn(StartFiring) end
end)
UserInputService.InputEnded:Connect(function(input)
	if not Ours() or not PlayerSettings.Is("Fire", input) then return end
	if Equipped then Equipped.Triggered = false end
end)
ApplyKeys()
PlayerSettings.Changed:Connect(ApplyKeys)



local AmmoMenu = require(script.Parent:WaitForChild("AmmoMenu"))
local HOLD_FOR_MENU = 0.3
local reloadPressedAt = nil
local reloadOnTap = false
local function CarriedKinds(tool: Tool)
	if AmmoTypes.Infinite(tool) then
		local all = {}
		for _, variant in AmmoTypes.Order do
			if AmmoTypes.Fits(tool, variant) then table.insert(all, { variant, math.huge }) end
		end
		return all
	end
	return AmmoTypes.Carried(tool, { LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character })
end
ReloadAction.Pressed:Connect(function()
	local gun = Equipped
	if not gun then return end
	if AmmoMenu.IsOpen() then AmmoMenu.Close() return end
	local kinds = CarriedKinds(gun.Tool)
	local loaded = AmmoTypes.Loaded(gun.Tool)

	reloadOnTap = not (#kinds == 0 or (#kinds == 1 and kinds[1][1] == loaded))
	if not reloadOnTap then task.spawn(Reload) end
	local pressedAt = os.clock()
	reloadPressedAt = pressedAt
	task.delay(HOLD_FOR_MENU, function()
		if reloadPressedAt ~= pressedAt or Equipped ~= gun then return end
		local choices = AmmoTypes.Choices(gun.Tool, { LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character })
		if #choices < 2 then return end
		reloadOnTap = false
		AmmoMenu.Open(choices, AmmoTypes.Loaded(gun.Tool), AmmoTypes.Of(gun.Tool), function(variant)
			if Equipped ~= gun then return end
			for _, choice in choices do
				if choice[1] == variant then SwapRounds(gun, variant, choice[2]) end
			end
		end)
	end)
end)
ReloadAction.Released:Connect(function()
	local pressedAt = reloadPressedAt
	reloadPressedAt = nil
	if AmmoMenu.IsOpen() then AmmoMenu.Release() return end


	if reloadOnTap and pressedAt then task.spawn(Reload) end
end)


RackAction.Pressed:Connect(function()
	if UserInputService:IsKeyDown(Enum.KeyCode.F) and PromptKey(Enum.KeyCode.F) then return end
	task.spawn(Rack, Equipped)
end)



local railPressedAt = nil
UserInputService.InputBegan:Connect(function(input)
	if not PlayerSettings.Is("Rail", input) or UserInputService:GetFocusedTextBox() or PromptKey(input.KeyCode) then return end
	if not RailKey.Shared(LocalPlayer.Character) then
		ToggleRail()
		return
	end
	local gun, pressedAt = Equipped, os.clock()
	railPressedAt = pressedAt
	task.delay(RailKey.HOLD, function()
		if railPressedAt == pressedAt and Equipped == gun then ToggleRail() end
	end)
end)
UserInputService.InputEnded:Connect(function(input)
	if PlayerSettings.Is("Rail", input) then railPressedAt = nil end
end)


FireAction.Pressed:Connect(function()
	GunCrosshair.Tap(nil)
	task.spawn(StartFiring)
end)




local SPIN_DOWN = 1.2
RunService.Heartbeat:Connect(function(dt)
	local character = LocalPlayer.Character
	if not character then return end
	local gun = Equipped

	local reloading = if gun and gun.Reloading then true else nil
	if character:GetAttribute("ReloadingLocal") ~= reloading then character:SetAttribute("ReloadingLocal", reloading) end
	local spinUp = gun and gun.Tool:GetAttribute("SpinUp")
	if not spinUp then
		if character:GetAttribute("GunSpinLocal") ~= nil then
			character:SetAttribute("GunSpinLocal", nil)
			character:SetAttribute("GunSpinAmount", nil)
		end
		return
	end
	local want = CanSpin(gun) and (gun.Triggered or PlayerSettings.Held("Aim"))
	gun.Spin = math.clamp((gun.Spin or 0) + (if want then dt / spinUp else -dt / SPIN_DOWN), 0, 1)
	character:SetAttribute("GunSpinLocal", want)
	character:SetAttribute("GunSpinAmount", gun.Spin)
end)
FireAction.Released:Connect(function()
	if Equipped then Equipped.Triggered = false end
end)


task.spawn(function()

	local gui = LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("GunButtons", math.huge)
	for button, action in { ReloadButton = ReloadAction, FiremodeButton = FiremodeAction, FireButton = FireAction } do
		local binding = action:FindFirstChild("TouchBinding")
		if binding then binding.UIButton = gui:WaitForChild(button) end
	end



	for _, name in { "ReloadButton", "FiremodeButton" } do
		local edge = Instance.new("UIStroke")
		edge.Color, edge.Transparency, edge.Thickness, edge.ApplyStrokeMode = Color3.new(1, 1, 1), 0.6, 1.5, Enum.ApplyStrokeMode.Border
		edge.Parent = gui:WaitForChild(name)
	end
	local aim = gui.ReloadButton:Clone()
	aim.Name = "AimButton"
	aim.Parent = gui
	local rail = gui.ReloadButton:Clone()
	rail.Name = "RailButton"
	rail.Visible = false
	if rail:IsA("TextButton") then rail.Text = "" end
	rail.Parent = gui

	local function Icon(button: GuiButton, image: string): ImageLabel
		if button:IsA("TextButton") then button.Text = "" end
		local icon = button:FindFirstChild("Icon") or Instance.new("ImageLabel")
		icon.Name = "Icon"
		icon.BackgroundTransparency = 1
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Size = UDim2.fromScale(0.56, 0.56)
		icon.Image = image
		icon.Parent = button
		return icon
	end
	Icon(gui.FireButton, GUN_ICONS.Fire)
	Icon(gui.ReloadButton, GUN_ICONS.Reload)
	local aimIcon = Icon(aim, GUN_ICONS.Aim)
	ModeIcon = Icon(gui.FiremodeButton, GUN_ICONS.Semi)
	ShowFiremode(Equipped and Equipped.Firemode)

	local torch = Instance.new("Frame")
	torch.BackgroundTransparency = 1
	torch.AnchorPoint, torch.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	torch.Size, torch.Rotation = UDim2.fromScale(0.6, 0.6), -45
	torch.Name, torch.Parent = "Icon", rail
	local function Bar(x: number, y: number, width: number, height: number, turn: number): Frame
		local bar = Instance.new("Frame")
		bar.BorderSizePixel = 0
		bar.AnchorPoint, bar.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(x, y)
		bar.Size, bar.Rotation = UDim2.fromScale(width, height), turn
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.25, 0)
		corner.Parent = bar
		bar.Parent = torch
		return bar
	end
	local bars = { Bar(0.23, 0.5, 0.46, 0.24, 0), Bar(0.55, 0.5, 0.2, 0.44, 0), Bar(0.86, 0.5, 0.24, 0.08, 0) }
	local sideRays = { Bar(0.84, 0.24, 0.24, 0.08, -30), Bar(0.84, 0.76, 0.24, 0.08, 30) }




	local function Put(id: string, button: GuiObject, size: number, x: number, y: number, here: boolean?)
		button.Size = UDim2.fromOffset(size, size)
		HudLayout.Put(id, button, Vector2.new(0.5, 0.5), UDim2.fromOffset(math.floor(x), math.floor(y)), 1, here)
	end
	local function Place()


		local brake = LocalPlayer:GetAttribute("GunAtPedals")
		if typeof(brake) == "Vector3" then
			local size, corner = brake.Z, Vector2.new(brake.X, brake.Y) - gui.AbsolutePosition
			local fire, x = math.floor(size * 1.6), corner.X + size * 25 / 14
			Put("Fire", gui.FireButton, fire, x, corner.Y - size * 2 / 7 - 10 - fire / 2, true)
			local columnX, reloadY = x - fire / 2 - 8 - size / 2, corner.Y - 10 - size / 2
			Put("Reload", gui.ReloadButton, size, columnX, reloadY, true)
			Put("Aim", aim, size, columnX, reloadY - size - 12, true)
			return
		end
		local home, width = HudLayout.Home("Jump")
		if not (home and width) then return end
		local s = math.max(width, 56)
		local centre = home - gui.AbsolutePosition
		local fire = math.floor(s * 1.3)
		local small = math.max(math.floor(s * 0.85), 52)
		local fireY = centre.Y - s / 2 - 14 - fire / 2
		Put("Fire", gui.FireButton, fire, centre.X, fireY)
		local columnX = centre.X - fire / 2 - 10 - small / 2
		Put("Aim", aim, small, columnX, fireY - small / 2 - 6)
		Put("Reload", gui.ReloadButton, small, columnX, fireY + small / 2 + 6)
	end
	Place()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(Place)
	LocalPlayer:GetAttributeChangedSignal("GunAtPedals"):Connect(Place)
	task.spawn(function()

		for _ = 1, 20 do task.wait(0.5) Place() end
	end)
	HudLayout.Placed:Connect(function(id: string)
		if id == "Jump" then Place() end
	end)
	local idle, lit = aim.BackgroundColor3, Color3.fromRGB(205, 170, 90)

	local function LitIcon(id: string): Color3
		return if HudLayout.Get(id).k == 3 then lit else Color3.new(0, 0, 0)
	end
	local function Paint()
		local on = LocalPlayer:GetAttribute("TouchAim") == true
		aim.BackgroundColor3 = if on then lit else HudLayout.Colour("Aim", idle)
		aimIcon.ImageColor3 = if on then LitIcon("Aim") else Color3.new(1, 1, 1)
	end
	aim.Activated:Connect(function()
		LocalPlayer:SetAttribute("TouchAim", not LocalPlayer:GetAttribute("TouchAim") or nil)
	end)
	LocalPlayer:GetAttributeChangedSignal("TouchAim"):Connect(Paint)

	RailPaint = function(on: boolean, laser: boolean)
		rail.BackgroundColor3 = if on then lit else HudLayout.Colour("Light", idle)
		for _, list in { bars, sideRays } do
			for _, bar in list do bar.BackgroundColor3 = if on then LitIcon("Light") else Color3.new(1, 1, 1) end
		end
		for _, ray in sideRays do ray.Visible = not laser end
	end
	RailButton = rail
	for _, button in { gui.FireButton, gui.ReloadButton, gui.FiremodeButton, aim, rail } do UIStyle.Follow(button) end
	rail.Activated:Connect(ToggleRail)
	for id, button in { Fire = gui.FireButton, Reload = gui.ReloadButton } do
		HudLayout.Watch(id, function() HudLayout.Button(id, button) end)
	end
	HudLayout.Watch("Mode", function()
		HudLayout.Button("Mode", gui.FiremodeButton)
		TouchTray.Set("Mode", gui.FiremodeButton, HudLayout.On("Mode"))
		TouchTray.Face("Mode", gui.FiremodeButton)
	end)
	HudLayout.Watch("Aim", function()
		HudLayout.Button("Aim", aim)
		aim.Visible = HudLayout.On("Aim")
		if not aim.Visible then LocalPlayer:SetAttribute("TouchAim", nil) end
		Paint()
	end)
	HudLayout.Watch("Light", function()
		HudLayout.Button("Light", rail)
		TouchTray.Face("Light", rail)
		ShowRail()
	end)
end)


UnloadAction.Pressed:Connect(function()
	if UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.DPadLeft) and PromptKey(Enum.KeyCode.DPadLeft) then return end
	local gun = Equipped
	if not gun or gun.Reloading or HandsFull() then return end
	local ammo, reserve = gun.Tool:FindFirstChild("Ammo"), gun.Tool:FindFirstChild("ReserveAmmo")
	if (ammo and ammo.Value or 0) + (reserve and reserve.Value or 0) <= 0 then
		GunCrosshair.Hint("Nothing to unload")
		return
	end
	ShellLoad.Forget(gun.Count)
	ShellLoad.Forget(gun.Spare)
	UnloadRE:FireServer(gun.Tool)
end)



local function SteeringBike(): boolean
	local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local car = CarExit.CarOf(seat)
	return car ~= nil and seat.Name == "DriverSeat" and car:GetAttribute("Bike") ~= nil
end
local modePressedAt = nil
FiremodeAction.Pressed:Connect(function()
	if UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.DPadUp) and PromptKey(Enum.KeyCode.DPadUp) then return end
	local gun = Equipped
	if not gun then return end
	if not UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.DPadUp) or not GunMods.FittedBySlot(gun.Tool).Rail or SteeringBike() then
		FiremodeRE:FireServer(gun.Tool)
		return
	end
	local pressedAt = os.clock()
	modePressedAt = pressedAt
	task.delay(RailKey.HOLD, function()
		if modePressedAt ~= pressedAt then return end
		modePressedAt = nil
		if Equipped == gun then ToggleRail() end
	end)
end)
FiremodeAction.Released:Connect(function()
	if not modePressedAt then return end
	modePressedAt = nil
	if Equipped then FiremodeRE:FireServer(Equipped.Tool) end
end)

FiremodeRE.OnClientEvent:Connect(function(tool, firemode)
	if Equipped and Equipped.Tool == tool and type(firemode) == "string" then
		Equipped.Firemode = firemode
		ShowFiremode(firemode)
	end
end)



local function DamageNumber(hit: Model | Vector3, damage: number, headshot: boolean)
	local from = hit
	if typeof(hit) == "Instance" then
		local head = hit:FindFirstChild("Head")
		if not (head and head:IsA("BasePart")) then return end
		from = head.Position
	end
	local spot = Instance.new("Attachment")
	spot.Name = "DamageNumber"
	spot.Parent = workspace.Terrain

	local side = (if math.random() < 0.5 then -1 else 1) * (1.3 + math.random() * 0.9)
	spot.WorldPosition = from + Camera.CFrame.RightVector * side + Vector3.yAxis * (math.random() - 0.4)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(90, if headshot then 34 else 28)
	gui.StudsOffset = Vector3.new(0, 0, 2)
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Parent = spot
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Text = tostring(damage)
	label.TextColor3 = if headshot then Color3.fromRGB(240, 100, 95) else Color3.new(1, 1, 1)
	label.FontFace = UIStyle.Current().Bold
	label.TextScaled = true
	UIStyle.Outline(label)
	label.Parent = gui
	TweenService:Create(gui, TweenInfo.new(1), { StudsOffsetWorldSpace = Vector3.new(0, 0.8, 0) }):Play()
	local fade = TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(label, fade, { TextTransparency = 1 }):Play()
	local outline = label:FindFirstChildOfClass("UIStroke")
	if outline then TweenService:Create(outline, fade, { Transparency = 1 }):Play() end
	Debris:AddItem(spot, 1.1)
end

HitConfirmRE.OnClientEvent:Connect(function(headshot: boolean, downed: boolean?, hit: (Model | Vector3)?, damage: number?)
	if hit and damage then DamageNumber(hit, damage, headshot) end
	if not Equipped then return end
	GunCrosshair.Hit(headshot, downed)
	if not HitTick.Play() then PlayFeedback("Hitmarker") end
	if headshot then PlayFeedback("Headshot") end


	if downed then
		local folder = FeedbackSounds:FindFirstChild("Headshot")
		local source = folder and folder:FindFirstChildWhichIsA("Sound")
		if source then
			local thud = source:Clone()
			thud.PlaybackSpeed = 0.62
			thud.Volume = 0.3
			thud.Parent = SoundService
			task.delay(0.07, function()
				if os.clock() - (LocalPlayer:GetAttribute("KillThud") or -math.huge) > 0.3 then thud:Play() end
			end)
			Debris:AddItem(thud, 3)
		end
	end
end)

UserInputService.TouchStarted:Connect(function(touch, processed)
	if not processed then GunCrosshair.LastTouch = Vector2.new(touch.Position.X, touch.Position.Y) end
end)

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	SetGunUi(Equipped ~= nil)
end)

LocalPlayer.CharacterAdded:Connect(OnCharacterAdded)
if LocalPlayer.Character then OnCharacterAdded(LocalPlayer.Character) end
