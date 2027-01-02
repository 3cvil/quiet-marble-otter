--!strict


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

type Limits = { Most: number, Least: number }
local usual: { [UITextSizeConstraint]: Limits } = {}
local set: { [UITextSizeConstraint]: Limits } = {}

local function Fit(limit: UITextSizeConstraint)
	local given = set[limit]
	if not given or limit.MaxTextSize ~= given.Most or limit.MinTextSize ~= given.Least then
		usual[limit] = { Most = limit.MaxTextSize, Least = limit.MinTextSize }
	end
	local own, scale = usual[limit], TvSize.Inside(limit.Parent)
	local most, least = math.min(math.round(own.Most * scale), 100), math.round(own.Least * scale)
	set[limit] = { Most = most, Least = least }
	if limit.MaxTextSize ~= most then limit.MaxTextSize = most end
	if limit.MinTextSize ~= least then limit.MinTextSize = least end
end

local function Watch(thing: Instance)
	if not thing:IsA("UITextSizeConstraint") or usual[thing] then return end
	local label = thing.Parent
	if not (label and label:IsA("GuiObject")) then return end
	Fit(thing)
	label:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() Fit(thing) end)
	thing.Destroying:Once(function() usual[thing], set[thing] = nil, nil end)
end

local started = false
local function Start()
	if started or not TvSize.On() then return end
	started = true
	playerGui.DescendantAdded:Connect(Watch)
	for i, thing in playerGui:GetDescendants() do
		Watch(thing)
		if i % 1000 == 0 then task.wait() end
	end
end
Start()
TvSize.Changed(Start)
