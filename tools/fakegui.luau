


local fs, luau, rbx = require("./gamefiles"), require("@lune/luau"), require("@lune/roblox")



local sources: { [string]: string } = {}
local function Read(folder: string)
	for _, name in fs.readDir(folder) do
		local path = `{folder}/{name}`
		if fs.isDir(path) then
			Read(path)
		elseif string.match(name, "%.luau$") then
			sources[path] = string.gsub(fs.readFile(path), "\r\n", "\n")
		end
	end
end
Read("src/ReplicatedStorage")
Read("src/StarterPlayerScripts")


return function(options)
	local WIDE, HIGH = options.Width or 1280, options.Height or 720
	local world = { Now = 100, Settings = options.Settings or {}, Modules = {}, Warnings = {}, Played = {}, Sent = {}, Objects = {} }





	local queue = {}
	local task = {}
	local function Resume(co, ...)
		local ok, problem = coroutine.resume(co, ...)
		if not ok then error(debug.traceback(co, tostring(problem)), 0) end
	end
	local function At(when, co, ...)
		table.insert(queue, { When = when, Co = co, Args = table.pack(...) })
		return co
	end
	local function Thread(f) return if type(f) == "thread" then f else coroutine.create(f) end
	function task.delay(seconds, f, ...) return At(world.Now + (seconds or 0), Thread(f), ...) end
	function task.defer(f, ...) return At(world.Now, Thread(f), ...) end
	function task.spawn(f, ...) local co = Thread(f) Resume(co, ...) return co end
	function task.wait(seconds) At(world.Now + (seconds or 0.03), coroutine.running(), seconds or 0.03) return coroutine.yield() end
	function task.cancel(co) for i, entry in queue do if entry.Co == co then table.remove(queue, i) return end end end
	local function Settle()
		local i = 1
		while i <= #queue do
			local entry = queue[i]
			if entry.When <= world.Now then
				table.remove(queue, i)
				Resume(entry.Co, table.unpack(entry.Args, 1, entry.Args.n))
				i = 1
			else
				i += 1
			end
		end
	end

	local function Signal()
		local links, signal = {}, {}
		function signal:Connect(f)
			local link = { Connected = true, F = f }
			function link:Disconnect()
				link.Connected = false
				local i = table.find(links, link)
				if i then table.remove(links, i) end
			end
			table.insert(links, link)
			return link
		end
		function signal:Once(f)
			local link
			link = signal:Connect(function(...) link:Disconnect() f(...) end)
			return link
		end
		function signal:Fire(...)
			for _, link in table.clone(links) do
				if options.Deferred then
					task.defer(function(...) if link.Connected then link.F(...) end end, ...)
				elseif link.Connected then
					task.spawn(link.F, ...)
				end
			end
		end
		function signal:Wait() local co = coroutine.running() signal:Once(function(...) Resume(co, ...) end) return coroutine.yield() end
		function signal:Count() return #links end
		return signal
	end



	local proxy = {}
	local tagAdded, tagRemoved, tagged = {}, {}, {}
	local function TagSignal(list, tag) list[tag] = list[tag] or Signal() return list[tag] end
	local function In(object, root)
		local at = object
		while at do
			if at == root then return true end
			at = at._d.Parent
		end
		return false
	end
	local function New(class)
		local data = { Class = class, Children = {}, Attributes = {}, Tags = {}, Signals = {}, Changed = {}, Extra = {} }
		local ok, real = pcall(rbx.Instance.new, class)
		if ok then data.Real = real else assert(class == "BindableEvent" or class == "Path2D" or class == "HapticEffect", "no class " .. class) end
		if class == "Sound" then data.Extra.IsLoaded = true end
		if class == "BindableEvent" then
			data.Extra.Event = Signal()
		end
		return setmetatable({ _d = data }, proxy)
	end
	local game_ = New("Folder")
	local METHODS = {}
	function METHODS:GetChildren() return table.clone(self._d.Children) end
	function METHODS:GetDescendants()
		local all = {}
		local function Into(object) for _, child in object._d.Children do table.insert(all, child) Into(child) end end
		Into(self)
		return all
	end
	function METHODS:FindFirstChild(name, deep)
		for _, child in if deep then self:GetDescendants() else self._d.Children do if child.Name == name then return child end end
		return nil
	end
	function METHODS:FindFirstChildOfClass(class) for _, child in self._d.Children do if child._d.Class == class then return child end end return nil end
	function METHODS:FindFirstChildWhichIsA(class) for _, child in self._d.Children do if child:IsA(class) then return child end end return nil end
	function METHODS:FindFirstAncestorWhichIsA(class)
		local at = self._d.Parent
		while at and not at:IsA(class) do at = at._d.Parent end
		return at
	end
	METHODS.FindFirstAncestorOfClass = METHODS.FindFirstAncestorWhichIsA
	function METHODS:FindFirstAncestor(name)
		local at = self._d.Parent
		while at and at.Name ~= name do at = at._d.Parent end
		return at
	end
	function METHODS:WaitForChild(name, limit)
		while true do
			local child = self:FindFirstChild(name)
			if child or limit then return child end
			task.wait(0.03)
		end
	end
	function METHODS:SetAttribute(name, value)
		if self._d.Attributes[name] == value then return end
		self._d.Attributes[name] = value
		self:GetAttributeChangedSignal(name):Fire()
		if self._d.Signals.AttributeChanged then self._d.Signals.AttributeChanged:Fire(name) end
	end
	function METHODS:GetAttribute(name) return self._d.Attributes[name] end
	function METHODS:GetAttributes() return table.clone(self._d.Attributes) end
	function METHODS:GetAttributeChangedSignal(name) self._d.Changed["@" .. name] = self._d.Changed["@" .. name] or Signal() return self._d.Changed["@" .. name] end
	function METHODS:GetPropertyChangedSignal(name) self._d.Changed[name] = self._d.Changed[name] or Signal() return self._d.Changed[name] end
	function METHODS:IsA(class) return self._d.Class == class or (self._d.Real ~= nil and self._d.Real:IsA(class)) end
	function METHODS:GetFullName() return self.Name end
	function METHODS:IsDescendantOf(other) return self ~= other and In(self, if world.Environment and other == world.Environment.game then game_ else other) end
	function METHODS:HasTag(tag) return self._d.Tags[tag] == true end
	function METHODS:AddTag(tag)
		if self._d.Tags[tag] then return end
		self._d.Tags[tag] = true
		if In(self, game_) then TagSignal(tagAdded, tag):Fire(self) end
	end
	function METHODS:RemoveTag(tag)
		if not self._d.Tags[tag] then return end
		self._d.Tags[tag] = nil
		if In(self, game_) then TagSignal(tagRemoved, tag):Fire(self) end
	end
	function METHODS:Clone()
		local copy = New(self._d.Class)
		for name in self._d.Set or {} do copy[name] = self[name] end
		for name, value in self._d.Attributes do copy._d.Attributes[name] = value end
		for tag in self._d.Tags do copy._d.Tags[tag] = true end
		for _, child in self._d.Children do child:Clone().Parent = copy end
		return copy
	end
	function METHODS:Destroy()
		if self._d.Dead then return end
		self._d.Dead = true
		self.Destroying:Fire()
		self.Parent = nil
		for _, child in table.clone(self._d.Children) do child:Destroy() end
	end
	function METHODS:ClearAllChildren() for _, child in table.clone(self._d.Children) do child:Destroy() end end
	function METHODS:Fire(...) self._d.Extra.Event:Fire(...) end

	function METHODS:CaptureFocus() if world.Focus ~= self then world.Focus = self self.Focused:Fire() end end
	function METHODS:ReleaseFocus(enter) if world.Focus == self then world.Focus = nil self.FocusLost:Fire(enter == true) end end
	function METHODS:IsFocused() return world.Focus == self end
	for _, name in { "Stop", "Resume", "ApplyMesh" } do METHODS[name] = function() end end
	function METHODS:Play() if self._d.Class == "Sound" then table.insert(world.Played, self.Name) end end

	local SIGNALS = { "InputBegan", "InputEnded", "InputChanged", "Activated", "MouseEnter", "MouseLeave", "SelectionGained", "SelectionLost", "Destroying",
		"DescendantAdded", "DescendantRemoving", "ChildAdded", "ChildRemoved", "Focused", "FocusLost", "MouseButton1Down", "MouseButton1Up", "MouseButton2Click", "SecondaryActivated", "Ended", "Changed", "AttributeChanged" }
	local NEW_PROPERTIES = { "ScreenInsets", "ClipToDeviceSafeArea", "SafeAreaCompatibility", "LineJoinMode", "BorderStrokePosition", "GuiState" }

	local BESIDE = { "Part0", "Part1", "Attachment0", "Attachment1", "Adornee", "PrimaryPart", "LocalTransparencyModifier", "AssemblyLinearVelocity", "Transform", "CameraSubject", "CurrentCamera",
		"CageMeshContent", "CageOrigin", "ColorMapContent", "TextureContent", "MeshContent", "MeshSize" }
	local world_Rect

	proxy.__tostring = function(self) return self._d.Class .. " " .. tostring(self.Name) end
	proxy.__index = function(self, key)
		local data = rawget(self, "_d")
		if METHODS[key] and data.Extra[key] == nil then return METHODS[key] end
		if key == "Parent" then return data.Parent end
		if table.find(SIGNALS, key) then data.Signals[key] = data.Signals[key] or Signal() return data.Signals[key] end
		if data.Extra[key] ~= nil then return data.Extra[key] end
		if key == "AbsoluteSize" or key == "AbsolutePosition" or key == "TextBounds" or key == "AbsoluteContentSize" or key == "AbsoluteCanvasSize" or key == "AbsoluteWindowSize" then
			local at = if self:IsA("GuiBase2d") then self else data.Parent
			local x, y, w, h = world_Rect(at)
			if key == "TextBounds" and options.TextBounds then return rbx.Vector2.new(#string.gsub(self.Text, "<[^>]*>", "") * self.TextSize * 0.55, self.TextSize * 1.2) end
			return if key == "AbsolutePosition" then rbx.Vector2.new(x, y) else rbx.Vector2.new(w, h)
		end
		if table.find(NEW_PROPERTIES, key) then return nil end
		if data.Real then
			local ok, value = pcall(function() return data.Real[key] end)
			if ok then return value end
		end
		for _, child in data.Children do if child.Name == key then return child end end
		if key == "Position" and self:IsA("BasePart") then return self.CFrame.Position end
		if key == "LocalTransparencyModifier" and (self:IsA("BasePart") or self:IsA("Decal") or self:IsA("ParticleEmitter")) then return 0 end
		if key == "GameplayPaused" then return false end
		error(`{key} is not a property or child of {self}`, 2)
	end
	proxy.__newindex = function(self, key, value)
		local data = rawget(self, "_d")
		if key == "Parent" then
			local old = data.Parent
			if old == value then return end
			assert(not (data.Dead and value), "parenting something destroyed")
			local inside = { self, table.unpack(self:GetDescendants()) }
			local was, now = In(self, game_), value ~= nil and In(value, game_)
			local at = old
			while at do
				if at._d.Signals.DescendantRemoving then for _, object in inside do at._d.Signals.DescendantRemoving:Fire(object) end end
				at = at._d.Parent
			end
			if old then table.remove(old._d.Children, table.find(old._d.Children, self)) end
			data.Parent = value
			if was and not now then
				for _, object in inside do for tag in object._d.Tags do TagSignal(tagRemoved, tag):Fire(object) end end
			end
			if old and old._d.Signals.ChildRemoved then old._d.Signals.ChildRemoved:Fire(self) end
			if not value then return end
			table.insert(value._d.Children, self)
			if value._d.Signals.ChildAdded then value._d.Signals.ChildAdded:Fire(self) end
			at = value
			while at do
				if at._d.Signals.DescendantAdded then for _, object in inside do at._d.Signals.DescendantAdded:Fire(object) end end
				at = at._d.Parent
			end
			if now and not was then
				for _, object in inside do for tag in object._d.Tags do TagSignal(tagAdded, tag):Fire(object) end end
			end
			return
		end
		if table.find(NEW_PROPERTIES, key) then return end
		if type(value) == "number" then
			assert(value == value, "NaN in " .. key)
			if key == "ZIndex" or key == "MaxVisibleGraphemes" or key == "LayoutOrder" or key == "DisplayOrder" then value = math.round(value) end
			if string.find(key, "Transparency") then value = string.unpack("f", string.pack("f", value)) end
		end
		if data.Class == "Path2D" or data.Class == "HapticEffect" or table.find(BESIDE, key) or key == "SoundGroup" or key == "SelectionImageObject" or string.find(key, "^NextSelection") then
			data.Extra[key] = value
			if data.Changed[key] then data.Changed[key]:Fire() end
			return
		end
		local known, before = pcall(function() return data.Real[key] end)
		if not known then before = nil end
		data.Real[key] = value
		data.Set = data.Set or {}
		data.Set[key] = true
		if before ~= value then
			if data.Changed[key] then data.Changed[key]:Fire() end
			if data.Signals.Changed then data.Signals.Changed:Fire(key) end
		end
	end
	world.New, world.Game, world.Signal = New, game_, Signal



	local Measure
	local function Child(object, class) return object:FindFirstChildOfClass(class) end
	local function Padding(object, w, h, scale)
		local pad = Child(object, "UIPadding")
		if not pad then return 0, 0, 0, 0 end
		local function One(d, whole) return d.Scale * whole + d.Offset * scale end
		return One(pad.PaddingLeft, w), One(pad.PaddingTop, h), One(pad.PaddingRight, w), One(pad.PaddingBottom, h)
	end
	local function Laid(parent)
		local list = {}
		for _, child in parent._d.Children do if child:IsA("GuiObject") and child.Visible then table.insert(list, child) end end
		table.sort(list, function(a, b)
			if a.LayoutOrder ~= b.LayoutOrder then return a.LayoutOrder < b.LayoutOrder end
			return table.find(parent._d.Children, a) < table.find(parent._d.Children, b)
		end)
		return list
	end

	local function Cells(grid, w, h, scale)
		local size, gap = grid.CellSize, grid.CellPadding
		local cw, ch = size.X.Scale * w + size.X.Offset * scale, size.Y.Scale * h + size.Y.Offset * scale
		local gw, gh = gap.X.Scale * w + gap.X.Offset * scale, gap.Y.Scale * h + gap.Y.Offset * scale
		return cw, ch, gw, gh, math.max(1, math.floor((w + gw + 0.01) / math.max(cw + gw, 1)))
	end
	function Measure(object, roomW, roomH, parentScale)
		local own = Child(object, "UIScale")
		local scale = parentScale * (if own then own.Scale else 1)
		local size, auto = object.Size, object.AutomaticSize.Name
		local w = size.X.Scale * roomW + size.X.Offset * scale
		local h = size.Y.Scale * roomH + size.Y.Offset * scale
		local most = Child(object, "UISizeConstraint")
		if most then w, h = math.min(w, most.MaxSize.X * scale), math.min(h, most.MaxSize.Y * scale) end
		if auto ~= "None" then
			local limit = if most then most.MaxSize.X * scale else math.huge
			local cw, ch = 0, 0
			if object:IsA("TextLabel") or object:IsA("TextButton") then
				local text = string.gsub(object.Text, "<[^>]*>", "")
				local long = #text * object.TextSize * 0.55 * scale
				cw, ch = math.min(long, limit), math.max(1, math.ceil(long / limit)) * object.TextSize * 1.2 * scale
			end
			local list = Child(object, "UIListLayout")
			local across = list and list.FillDirection.Name == "Horizontal"
			local left, top, right, bottom = Padding(object, w, h, scale)
			local kids, grid = Laid(object), Child(object, "UIGridLayout")
			if grid then
				local _, tall, _, gap, across_ = Cells(grid, w - left - right, h, scale)
				local rows = math.ceil(#kids / across_)
				ch, kids = math.max(0, rows * (tall + gap) - gap), {}
			end
			for i, child in kids do
				local kw, kh = Measure(child, if auto ~= "Y" then 0 else w - left - right, if auto ~= "X" then 0 else h - top - bottom, scale)
				local gap = if list and i > 1 then list.Padding.Offset * scale else 0
				if across then cw += kw + gap; ch = math.max(ch, kh)
				elseif list then ch += kh + gap; cw = math.max(cw, kw)
				else
					cw, ch = math.max(cw, child.Position.X.Offset * scale + kw), math.max(ch, child.Position.Y.Offset * scale + kh)
				end
			end
			if auto ~= "Y" then w = math.max(w, cw + left + right) end
			if auto ~= "X" then h = math.max(h, ch + top + bottom) end
		end
		return w, h, scale
	end
	function world_Rect(object)
		if not object or not object:IsA("GuiObject") then return 0, 0, WIDE, HIGH, 1 end
		local parent = object._d.Parent
		local px, py, pw, ph, ps = world_Rect(parent)
		local left, top, right, bottom = 0, 0, 0, 0
		if parent then left, top, right, bottom = Padding(parent, pw, ph, ps) end
		px += left; py += top; pw -= left + right; ph -= top + bottom
		if parent and parent:IsA("ScrollingFrame") then px, py = px - parent.CanvasPosition.X, py - parent.CanvasPosition.Y end
		local w, h, scale = Measure(object, pw, ph, ps)
		local grid = parent and Child(parent, "UIGridLayout")
		if grid and parent:IsA("GuiObject") then
			local cw, ch, gw, gh, across = Cells(grid, pw, ph, ps)
			local i = (table.find(Laid(parent), object) or 1) - 1
			return px + i % across * (cw + gw), py + i // across * (ch + gh), cw, ch, scale
		end
		local list = parent and Child(parent, "UIListLayout")
		if list and parent:IsA("GuiObject") then
			local across, along, total = list.FillDirection.Name == "Horizontal", 0, 0
			local kids, mine = Laid(parent), 0
			for i, child in kids do
				local kw, kh = Measure(child, pw, ph, ps)
				if child == object then mine = along end
				along += (if across then kw else kh) + list.Padding.Offset * ps
				total = along - list.Padding.Offset * ps
			end
			local sideways, updown = list.HorizontalAlignment.Name, list.VerticalAlignment.Name
			local freeX, freeY = pw - (if across then total else w), ph - (if across then h else total)
			local x = px + (if sideways == "Center" then freeX / 2 elseif sideways == "Right" then freeX else 0) + (if across then mine else 0)
			local y = py + (if updown == "Center" then freeY / 2 elseif updown == "Bottom" then freeY else 0) + (if across then 0 else mine)
			return x, y, w, h, scale
		end
		local at, anchor = object.Position, object.AnchorPoint
		return px + at.X.Scale * pw + at.X.Offset * ps - anchor.X * w, py + at.Y.Scale * ph + at.Y.Offset * ps - anchor.Y * h, w, h, scale
	end
	world.Rect = world_Rect



	local player, playerGui = New("Folder"), New("Folder")
	player.Name, playerGui.Name = "Player", "PlayerGui"
	player.Parent, playerGui.Parent = game_, player
	world.Player, world.Gui = player, playerGui
	local camera = { ViewportSize = rbx.Vector2.new(WIDE, HIGH), GetPropertyChangedSignal = function() return Signal() end }
	local workspace_ = New("Folder")
	workspace_.Name, workspace_._d.Extra.CurrentCamera = "Workspace", camera
	workspace_._d.Extra.GetServerTimeNow = function() return world.Now end
	workspace_.Parent = game_
	game_._d.Extra.PlaceVersion = 100
	local heartbeat, render = Signal(), Signal()
	local settingsChanged = Signal()
	world.Set = function(name, value) world.Settings[name] = value settingsChanged:Fire() end

	local tweens = {}
	local Enum = rbx.Enum
	local touch = options.Touch == true
	local function Service(properties)
		local signals = {}
		properties.GetPropertyChangedSignal = function(_, name) signals[name] = signals[name] or Signal() return signals[name] end
		return setmetatable(properties, { __index = function(_, key) if key ~= "SelectedObject" then error("no " .. key .. " on this service", 2) end return nil end })
	end
	local lighting, sounds = New("Folder"), New("Folder")
	lighting.Parent, sounds.Parent = game_, game_
	rawget(lighting, "_d").Extra.ClockTime = 13
	world.Services = {
		MarketplaceService = {},
		MaterialService = { FindFirstChild = function(_, name) return name end }, Lighting = lighting, SoundService = sounds, StarterGui = Service({ SetCore = function() end }),
		Players = { LocalPlayer = player, GetPlayers = function() return { player } end },
		RunService = { Heartbeat = heartbeat, RenderStepped = render, IsStudio = function() return false end, IsClient = function() return true end, IsServer = function() return false end },
		UserInputService = Service({ InputBegan = Signal(), InputEnded = Signal(), InputChanged = Signal(), TouchTapInWorld = Signal(), TouchEnabled = touch,
			PreferredInput = if touch then Enum.PreferredInput.Touch else Enum.PreferredInput.KeyboardAndMouse, GetFocusedTextBox = function() return world.Focus end,
			OnScreenKeyboardVisible = false, OnScreenKeyboardPosition = rbx.Vector2.zero }),
		GuiService = Service({ SetGameplayPausedNotificationEnabled = function() end, ReducedMotionEnabled = false, TopbarInset = rbx.Rect.new(150, 0, WIDE - 100, 58),
			ViewportDisplaySize = if options.Tv then Enum.DisplaySize.Large else Enum.DisplaySize.Medium, GetGuiInset = function() return rbx.Vector2.new(0, 58), rbx.Vector2.zero end }),
		CollectionService = {
			GetInstanceAddedSignal = function(_, tag) return TagSignal(tagAdded, tag) end,
			GetInstanceRemovedSignal = function(_, tag) return TagSignal(tagRemoved, tag) end,
			GetTagged = function(_, tag)
				local list = {}
				for _, object in game_:GetDescendants() do if object._d.Tags[tag] then table.insert(list, object) end end
				return list
			end,
		},
		TweenService = { Create = function(_, object, info, goal)
			local tween = { Object = object, Info = info, Goal = goal, Completed = Signal() }
			function tween:Play()
				for other in tweens do
					if other.Object == object then for name in goal do other.Goal[name] = nil end end
				end
				tween.Goal, tween.From, tween.Started = table.clone(goal), {}, world.Now + (info.Delay or 0)
				for name in goal do tween.From[name] = object[name] end
				tweens[tween] = true
			end
			function tween:Cancel() tweens[tween] = nil end
			return tween
		end },
		TextService = {}, ContentProvider = { PreloadAsync = function() end },
	}
	local function StepTweens()
		for tween in table.clone(tweens) do
			if world.Now < tween.Started then continue end
			local alpha = if tween.Info.Time <= 0 then 1 else math.min((world.Now - tween.Started) / tween.Info.Time, 1)
			for name, goal in tween.Goal do
				local from = tween.From[name]
				if tween.Object._d.Dead then continue end
				tween.Object[name] = if alpha >= 1 then goal elseif type(goal) == "number" then from + (goal - from) * alpha else from:Lerp(goal, alpha)
			end
			if alpha >= 1 then tweens[tween] = nil tween.Completed:Fire() end
		end
	end
	world.Run = function(seconds)
		local till = world.Now + seconds
		Settle()
		while world.Now < till do
			world.Now += 1 / 30
			Settle()
			StepTweens()
			heartbeat:Fire(1 / 30)
			render:Fire(1 / 30)
			Settle()
		end
	end




	local remotes, folders = {}, {}
	world.Remote = function(path) remotes[path] = remotes[path] or Signal() return remotes[path] end
	local function Path(path)
		if world.Objects[path] then return world.Objects[path] end
		return setmetatable({}, { __index = function(_, key)
			if key == "_path" then return path end
			if key == "Name" then return string.match(path, "[^/]+$") end
			if key == "GetChildren" then return function()
				local list = {}
				folders[path] = folders[path] or if fs.isDir("src/" .. path) then fs.readDir("src/" .. path) else {}
				for _, file in folders[path] do
					if string.find(file, "%.luau$") then table.insert(list, Path(path .. "/" .. string.gsub(file, "%.luau$", ""))) end
				end
				return list
			end end
			if key == "WaitForChild" or key == "FindFirstChild" then return function(_, name) return Path(path .. "/" .. name) end end
			if key == "Parent" then return Path((string.gsub(path, "/[^/]+$", ""))) end
			if key == "IsA" then return function() return true end end
			if key == "OnClientEvent" then return world.Remote(path) end
			if key == "FireServer" or key == "Fire" then return function(_, ...) table.insert(world.Sent, { path, ... }) end end
			if key == "InvokeServer" then return function(_, ...) table.insert(world.Sent, { path, ... }) return world.Answer(path, ...) end end
			return Path(path .. "/" .. key)
		end })
	end
	world.Services.ReplicatedStorage = Path("ReplicatedStorage")
	world.Path = Path
	world.Modules["ReplicatedStorage/PlayerSettings"] = {
		Get = function(name) return if world.Settings[name] ~= nil then world.Settings[name] elseif string.find(name, "^Layout") then "" else 0 end,
		Set = world.Set, Changed = settingsChanged, KeyLabel = function(id) return string.sub(id, 1, 1) end, Is = function() return false end,
	}
	local environment
	local loaded = {}
	local function Run(path, name)
		path = string.gsub(path, "^[^/]+/%.%./", "")
		local env = table.clone(environment)
		env.script = Path(path)
		return luau.load(assert(sources["src/" .. path .. name], "no script " .. path), { debugName = path, environment = env, injectGlobals = true })
	end
	local function Require(module)
		local path = module._path
		if world.Modules[path] ~= nil then return world.Modules[path] end
		if loaded[path] == nil then loaded[path] = table.pack(Run(path, ".luau")()) end
		return loaded[path][1]
	end
	environment = {
		game = setmetatable({}, { __index = function(_, key)
			if key == "GetService" then return function(_, name) return assert(world.Services[name], "no service " .. name) end end
			return game_[key]
		end }),
		workspace = workspace_, Instance = { new = New }, require = Require, task = task, warn = function(...) table.insert(world.Warnings, (...)) end,
		os = { clock = function() return world.Now end, time = os.time, date = os.date }, tick = function() return world.Now end,
		TweenInfo = { new = function(time, _, _, _, _, delay) return { Time = time or 1, Delay = delay } end }, Enum = Enum, RaycastParams = { new = function() return {} end },
	}
	for _, name in { "UDim2", "UDim", "Vector2", "Vector3", "Color3", "CFrame", "Font", "Rect", "ColorSequence", "ColorSequenceKeypoint", "NumberSequence",
		"NumberSequenceKeypoint", "NumberRange" } do environment[name] = rbx[name] end
	world.Environment = environment
	world.Require = function(path) return Require(Path("ReplicatedStorage/" .. path)) end

	world.Start = function(name) task.spawn(Run("StarterPlayerScripts/" .. name, ".client.luau")) world.Run(0.1) end
	world.Beside = function(name) return Require(Path("StarterPlayerScripts/" .. name)) end
	return world
end
