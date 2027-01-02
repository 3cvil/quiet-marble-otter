--!strict



local Players = game:GetService("Players")
local TvSize = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("TvSize"))
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local SMALLEST = 9
local LEAST = 0.68
local WORD_SPARE = 1.1

local function Watch(label: any)
	if not (label:IsA("TextLabel") or label:IsA("TextButton")) then return end
	local busy, queued = false, false
	local base, wrapped = 14, false
	local ownSize, ownWrapped = nil :: number?, nil :: boolean?

	local function Room(): number
		local pad = label:FindFirstChildWhichIsA("UIPadding")
		return label.AbsoluteSize.X - (if pad then (pad.PaddingLeft.Offset + pad.PaddingRight.Offset) * TvSize.Inside(label) else 0)
	end


	local function Fits(): boolean
		if label.TextFits then return true end
		if label.TextWrapped then return false end
		return label.TextBounds.X <= Room()
	end


	local function WordsFit(): boolean
		local text, longest = label.ContentText, 0
		for word in text:gmatch("%S+") do longest = math.max(longest, utf8.len(word) or #word) end
		return label.TextBounds.X * longest / math.max(utf8.len(text) or #text, 1) * WORD_SPARE <= Room()
	end

	local function Fit()
		if label.TextScaled or label.Text == "" or label.AbsoluteSize.X < 2 or label.AbsoluteSize.Y < 2 then return end
		busy = true
		if label.TextSize ~= ownSize then base = label.TextSize end
		if label.TextWrapped ~= ownWrapped then wrapped = label.TextWrapped end
		label.TextTruncate = Enum.TextTruncate.None
		label.TextSize, label.TextWrapped = base, wrapped
		local size, fits = base, Fits()
		local floor = math.min(base, math.max(SMALLEST, math.ceil(base * LEAST)))
		while not fits do
			if not wrapped and WordsFit() then
				label.TextWrapped = true
				fits = label.TextFits
				if fits then break end
				label.TextWrapped = false
			end
			size -= 1
			if size < floor then break end
			label.TextSize = size
			fits = Fits()
		end
		if not fits then label.TextTruncate = Enum.TextTruncate.AtEnd end
		if (label:GetAttribute("CutOff") == true) == fits then label:SetAttribute("CutOff", if fits then nil else true) end
		ownSize, ownWrapped = label.TextSize, label.TextWrapped
		busy = false
	end
	local function Queue()
		if busy or queued then return end
		queued = true
		task.defer(function()
			queued = false
			if label.Parent then Fit() end
		end)
	end

	local started = false
	local function Start()
		if started or label.TextTruncate == Enum.TextTruncate.None then return end
		started = true
		label:GetPropertyChangedSignal("Text"):Connect(Queue)
		label:GetPropertyChangedSignal("AbsoluteSize"):Connect(Queue)
		label:GetPropertyChangedSignal("TextSize"):Connect(function()
			if label.TextSize ~= ownSize then Queue() end
		end)
		Queue()
	end
	Start()
	if not started then label:GetPropertyChangedSignal("TextTruncate"):Connect(Start) end
end

playerGui.DescendantAdded:Connect(Watch)
for i, thing in playerGui:GetDescendants() do
	Watch(thing)
	if i % 1000 == 0 then task.wait() end
end
