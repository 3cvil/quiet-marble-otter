--!strict



local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local HudLayout = require(script.Parent:WaitForChild("HudLayout"))
local MenuLook = require(script.Parent:WaitForChild("MenuLook"))
local ScreenGrade = require(script.Parent:WaitForChild("ScreenGrade"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local Make = UIStyle.Make

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local RED, AMBER = Color3.fromRGB(240, 100, 95), Color3.fromRGB(240, 180, 60)
local WHOLE = 30
local DISC, RING = 22, 2
local HARDER: ScreenGrade.Look = { Saturation = -0.15, Contrast = 0.06 }
local PULSE = 1.22

local CombatIcon = {}
CombatIcon.SIZE = 32
CombatIcon.EDGE = (CombatIcon.SIZE - DISC - 2 * RING) / 2

export type Icon = {
	Object: CanvasGroup,
	Cover: (covered: boolean) -> (),
	Destroy: () -> (),
}

local safeAt, hot = 0, false
local onNews: ((started: boolean) -> ())? = nil

local function Round(props: { [string]: any }): Frame
	props.AnchorPoint, props.Position, props.BorderSizePixel = Vector2.new(0.5, 0.5), props.Position or UDim2.fromScale(0.5, 0.5), 0
	props.Size = UDim2.fromOffset(DISC, DISC)
	return Make("Frame", props, { Make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
end

function CombatIcon.New(parent: Instance): Icon
	local group: CanvasGroup = Make("CanvasGroup", { Name = "Combat", BackgroundTransparency = 1, GroupTransparency = 1, Visible = false,
		Size = UDim2.fromOffset(CombatIcon.SIZE, CombatIcon.SIZE), Parent = parent })
	local body: Frame = Make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1, Parent = group })
	local pulse: UIScale = Make("UIScale", { Parent = body })
	local disc = Round({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.35, Parent = body })
	Make("UIStroke", { Color = WHITE, Transparency = 0.8, Thickness = RING, Parent = disc })
	UIStyle.Follow(disc)

	local painted: { [Instance]: string } = {}

	local halves: { { Fade: UIGradient, From: number } } = {}
	for i = 0, 1 do
		local half = Make("Frame", { Position = UDim2.fromScale(0.5 - i * 0.5, 0), Size = UDim2.fromScale(0.5, 1), BackgroundTransparency = 1,
			ClipsDescendants = true, ZIndex = 2, Parent = body })
		local stroke = Make("UIStroke", { Thickness = RING, Parent = Round({ BackgroundTransparency = 1, Position = UDim2.fromScale(i, 0.5), Parent = half }) })
		local fade = Make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.499, 0),
			NumberSequenceKeypoint.new(0.501, 1), NumberSequenceKeypoint.new(1, 1) }), Parent = stroke })
		painted[stroke] = "Color"
		table.insert(halves, { Fade = fade, From = i * 180 })
	end
	for _, turn in { -45, -135 } do
		local blade = Make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(17, 2),
			Rotation = turn, BorderSizePixel = 0, ZIndex = 3, Parent = body }, { Make("UICorner", { CornerRadius = UDim.new(0, 1) }) })
		local guard = Make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(2, 6),
			BorderSizePixel = 0, Parent = blade }, { Make("UICorner", { CornerRadius = UDim.new(0, 1) }) })
		painted[blade], painted[guard] = "BackgroundColor3", "BackgroundColor3"
	end

	local covered, shown, ticking = false, false, false
	local colour: Color3? = nil
	local fading: Tween? = nil


	local function Step(): boolean
		local sample, left = HudLayout.Sample("Combat"), safeAt - os.clock()
		if not HudLayout.On("Combat") or not (sample or left > 0) then return false end
		local gone = 360 * (1 - (if sample then 0.7 else math.clamp(left / WHOLE, 0, 1)))
		for _, half in halves do half.Fade.Rotation = 180 + math.clamp(gone, half.From, half.From + 180) end
		local now = if hot or sample then RED else AMBER
		local ink = MenuLook.OnBox(now)
		if ink ~= colour then
			local info = TweenInfo.new(if shown and colour then 0.6 else 0)
			colour = ink
			for object, property in painted do
				TweenService:Create(object, info, { [property] = if object:IsA("Frame") then ink else now }):Play()
			end
		end
		return true
	end

	local function Fade(to: number, seconds: number)
		if fading then fading:Cancel() end
		local tween = TweenService:Create(group, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { GroupTransparency = to })
		fading = tween
		tween.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and not shown then group.Visible = false end
		end)
		tween:Play()
	end

	local function Refresh()
		local show = Step()
		if show then
			group.Visible = not covered
			Fade(HudLayout.Clear("Combat", 0), 0.25)
		elseif shown then
			Fade(1, 0.6)
		end
		shown = show
		if not show or ticking then return end
		ticking = true
		task.spawn(function()
			while shown and group.Parent do
				task.wait(0.1)
				if shown and not Step() then Refresh() end
			end
			ticking = false
		end)
	end

	local function News(started: boolean)

		if started or not shown then Refresh() else Step() end
		if not started or GuiService.ReducedMotionEnabled then return end
		pulse.Scale = PULSE
		TweenService:Create(pulse, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	onNews = News
	local unwatch = HudLayout.Watch("Combat", Refresh)

	return {
		Object = group,
		Cover = function(now: boolean)
			covered = now
			group.Visible = not now and (shown or group.GroupTransparency < 1)
		end,
		Destroy = function()
			unwatch()
			if onNews == News then onNews = nil end
			group:Destroy()
		end,
	}
end

task.spawn(function()
	local remotes = ReplicatedStorage:WaitForChild("RemoteEvents", 20)
	local remote = remotes and remotes:WaitForChild("InCombatUpdate", 20)
	if not remote or not remote:IsA("RemoteEvent") then return end
	remote.OnClientEvent:Connect(function(mode: any, _: any, untilSafe: any)
		local now, left = os.clock(), if type(untilSafe) == "number" then untilSafe else 0
		local started = (mode == true and not hot) or (left > 0 and safeAt <= now)
		hot, safeAt = mode == true, now + left
		ScreenGrade.Set("Combat", HARDER, if hot then 1 else 0, if hot then 0.4 else 2.5)
		if onNews then onNews(started) end
	end)
end)

return CombatIcon
