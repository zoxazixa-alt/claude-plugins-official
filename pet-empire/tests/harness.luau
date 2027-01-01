--!nolint
-- A small stand-in for the Roblox engine, run with Lune (https://lune-org.github.io).
-- It loads the built place file and runs the game's real scripts against it.
-- Classes, properties and property types are checked against Roblox's own API database:
-- setting a property that doesn't exist, or the wrong kind of value, fails the test.

local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local fs = require("@lune/fs")

local H = {}

-- Virtual time: tests that cover minutes of play finish in moments. ----------------
local now = 0
H.startTime = 1767571200 + 86400 * 2 -- a Wednesday, 00:00 UTC, so no weekend event is running
H.studio = false
H.jobId = "server-1"
local queue: { any } = {}
local sequence = 0
local function resume(thread, ...)
	local ok, err = coroutine.resume(thread, ...)
	if not ok then
		error(debug.traceback(thread, tostring(err)), 0)
	end
end
local function schedule(at, thread, args)
	sequence += 1
	table.insert(queue, { at = at, order = sequence, thread = thread, args = args })
end
local task = {}
function task.spawn(f, ...)
	local thread = if type(f) == "thread" then f else coroutine.create(f)
	resume(thread, ...)
	return thread
end
function task.delay(seconds, f, ...)
	local thread = coroutine.create(f)
	schedule(now + math.max(seconds, 1 / 60), thread, { ... })
	return thread
end
function task.defer(f, ...)
	local thread = coroutine.create(f)
	schedule(now, thread, { ... })
	return thread
end
function task.wait(seconds)
	local started = now
	schedule(now + math.max(seconds or 0, 1 / 60), coroutine.running(), {})
	coroutine.yield()
	return now - started
end
H.task = task

local function runDue()
	while true do
		local best
		for index, item in queue do
			if item.at <= now + 1e-9 and (not best or item.at < queue[best].at or (item.at == queue[best].at and item.order < queue[best].order)) then
				best = index
			end
		end
		if not best then
			return
		end
		local item = table.remove(queue, best)
		resume(item.thread, table.unpack(item.args))
	end
end

-- Signals ------------------------------------------------------------------------
local function newSignal()
	local signal = { handlers = {}, waiting = {} }
	function signal:Connect(f)
		local entry = { f = f }
		table.insert(self.handlers, entry)
		return { Disconnect = function()
			entry.f = nil
		end }
	end
	function signal:Wait()
		table.insert(self.waiting, coroutine.running())
		return coroutine.yield()
	end
	function signal:Fire(...)
		for _, entry in table.clone(self.handlers) do
			if entry.f then
				task.spawn(entry.f, ...)
			end
		end
		local waiting = self.waiting
		self.waiting = {}
		for _, thread in waiting do
			resume(thread, ...)
		end
	end
	return signal
end

-- Instances ----------------------------------------------------------------------
local meta = {}
local methods = {}
local EVENTS = {}
for _, name in { "ChildAdded", "ChildRemoved", "CharacterAdded", "PlayerAdded", "PlayerRemoving", "Heartbeat", "RenderStepped", "OnServerEvent", "OnClientEvent", "MouseEnter", "MouseLeave", "MouseButton1Down", "MouseButton1Up", "Activated", "PromptTriggered", "InputBegan", "MessageReceived" } do
	EVENTS[name] = true
end
-- Properties the engine works out while running, so the API database has no default for them.
local RUNTIME = { AbsoluteSize = true, LocalPlayer = true, Character = true, SelectedObject = true, CurrentCamera = true, GamepadEnabled = true, MouseEnabled = true, Adornee = true, Part0 = true, Part1 = true, PrimaryPart = true, AssemblyLinearVelocity = true, LookVector = true, Terrain = true, OnServerInvoke = true, UserId = true, RigType = true, StudsOffsetWorldSpace = true }

local function wrap(real)
	return setmetatable({ real = real, children = {}, parent = nil, signals = {}, values = {}, attributes = {}, dead = false }, meta)
end
local function raw(self, key)
	return rawget(self, key)
end
local function signalOf(self, name)
	local signals = raw(self, "signals")
	signals[name] = signals[name] or newSignal()
	return signals[name]
end
H.signal = signalOf

local function setParent(self, parent)
	local old = raw(self, "parent")
	if old == parent then
		return
	end
	assert(not (raw(self, "dead") and parent), "Parent of a destroyed instance is locked")
	if old then
		local siblings = raw(old, "children")
		table.remove(siblings, table.find(siblings, self))
	end
	rawset(self, "parent", parent)
	raw(self, "real").Parent = if parent then raw(parent, "real") else nil
	if old then
		signalOf(old, "ChildRemoved"):Fire(self)
	end
	if parent then
		table.insert(raw(parent, "children"), self)
		signalOf(parent, "ChildAdded"):Fire(self)
	end
end

function meta.__index(self, key)
	if methods[key] then
		return methods[key]
	end
	local real = raw(self, "real")
	if key == "Parent" then
		return raw(self, "parent")
	elseif key == "Name" or key == "ClassName" then
		return real[key]
	elseif EVENTS[key] then
		return signalOf(self, key)
	elseif RUNTIME[key] then
		return raw(self, "values")[key]
	end
	if real:IsA("BasePart") and key == "Position" then
		return real.CFrame.Position
	end
	local child = self:FindFirstChild(key)
	local ok, value = pcall(function()
		return real[key]
	end)
	if ok and value ~= nil and not (child and typeof(value) == "Instance") then
		return value
	end
	if child then
		return child
	end
	error(`{key} is not a valid member of {real.ClassName} "{real.Name}"`, 2)
end

function meta.__newindex(self, key, value)
	local real = raw(self, "real")
	if key == "Parent" then
		setParent(self, value)
	elseif RUNTIME[key] then
		raw(self, "values")[key] = value
		if key == "PrimaryPart" then
			real.PrimaryPart = raw(value, "real")
		elseif key == "StudsOffsetWorldSpace" then
			real[key] = value
		end
	elseif real:IsA("BasePart") and key == "Position" then
		real.CFrame = real.CFrame - real.CFrame.Position + value
	else
		assert(not EVENTS[key], key .. " is an event")
		real[key] = value -- Lune rejects unknown properties and wrong types here
	end
end
function meta.__tostring(self)
	return raw(self, "real").Name
end

function methods.IsA(self, class)
	return raw(self, "real"):IsA(class)
end
function methods.GetChildren(self)
	return table.clone(raw(self, "children"))
end
function methods.GetDescendants(self)
	local found = {}
	local function visit(item)
		for _, child in raw(item, "children") do
			table.insert(found, child)
			visit(child)
		end
	end
	visit(self)
	return found
end
function methods.FindFirstChild(self, name, recursive)
	for _, child in if recursive then self:GetDescendants() else raw(self, "children") do
		if raw(child, "real").Name == name then
			return child
		end
	end
	return nil
end
function methods.FindFirstChildOfClass(self, class)
	for _, child in raw(self, "children") do
		if raw(child, "real").ClassName == class then
			return child
		end
	end
	return nil
end
function methods.FindFirstChildWhichIsA(self, class, recursive)
	for _, child in if recursive then self:GetDescendants() else raw(self, "children") do
		if raw(child, "real"):IsA(class) then
			return child
		end
	end
	return nil
end
function methods.WaitForChild(self, name, timeout)
	local started = now
	while true do
		local child = self:FindFirstChild(name)
		if child then
			return child
		end
		if now - started > (timeout or 10) then
			if timeout then
				return nil
			end
			error(`Infinite yield possible on {self}:WaitForChild("{name}")`, 2)
		end
		task.wait()
	end
end
function methods.Destroy(self)
	for _, child in self:GetChildren() do
		child:Destroy()
	end
	setParent(self, nil)
	rawset(self, "dead", true)
end
function methods.Clone(self)
	local copy = wrap(raw(self, "real"):Clone())
	for _, child in raw(self, "children") do
		raw(copy, "real"):ClearAllChildren()
	end
	for _, child in raw(self, "children") do
		child:Clone().Parent = copy
	end
	return copy
end
function methods.GetAttribute(self, name)
	return raw(self, "attributes")[name]
end
function methods.SetAttribute(self, name, value)
	if raw(self, "attributes")[name] ~= value then
		raw(self, "attributes")[name] = value
		if value ~= nil then
			raw(self, "real"):SetAttribute(name, value)
		end
		signalOf(self, "attribute:" .. name):Fire()
	end
end
function methods.GetAttributeChangedSignal(self, name)
	return signalOf(self, "attribute:" .. name)
end
function methods.GetPropertyChangedSignal(self, name)
	return signalOf(self, "property:" .. name)
end
function methods.GetPivot(self)
	return if self:IsA("Model") then self.PrimaryPart.CFrame else self.CFrame
end
function methods.PivotTo(self, target)
	local origin = self:GetPivot()
	for _, item in self:GetDescendants() do
		if item:IsA("BasePart") then
			item.CFrame = target * origin:ToObjectSpace(item.CFrame)
		end
	end
end
-- Remotes copy their arguments, as the real ones do.
local function copy(value)
	if type(value) == "table" and getmetatable(value) == nil then
		local result = {}
		for key, item in value do
			assert(type(key) == "string" or type(key) == "number", "Remotes can't send this key")
			result[key] = copy(item)
		end
		return result
	end
	assert(type(value) ~= "function", "Remotes can't send functions")
	return value
end
local function copyAll(...)
	local packed = table.pack(...)
	for index = 1, packed.n do
		packed[index] = copy(packed[index])
	end
	return table.unpack(packed, 1, packed.n)
end
H.sent = {}
function methods.FireClient(self, player, ...)
	H.sent[self.Name] = (H.sent[self.Name] or 0) + 1
	if player == H.localPlayer then
		signalOf(self, "OnClientEvent"):Fire(copyAll(...))
	end
end
function methods.FireServer(self, ...)
	signalOf(self, "OnServerEvent"):Fire(H.localPlayer, copyAll(...))
end
function methods.InvokeServer(self, ...)
	task.wait(0.05) -- network delay
	return copyAll(self.OnServerInvoke(H.localPlayer, copyAll(...)))
end
function methods.GetPlayers(self)
	return self:GetChildren()
end
function methods.Create(_, item, info, goal)
	return { Play = function()
		for key, value in goal do
			item[key] = value
		end
	end }
end
function methods.SetCoreGuiEnabled(_, kind, enabled)
	assert(type(enabled) == "boolean" and kind)
end
function methods.GetTextSize(_, text, size)
	return roblox.Vector2.new(#text * size * 0.52, size)
end
function methods.AddItem(_, item, seconds)
	task.delay(seconds, function()
		item:Destroy()
	end)
end
-- Only straight-down rays are used. Checks the footprint of every part.
function methods.Raycast(self, origin, direction)
	local best, bestTop
	for _, part in H.rayParts do
		local size, frame = part.Size, part.CFrame
		local isCylinder = part:IsA("Part") and part.Shape == roblox.Enum.PartType.Cylinder
		local top = frame.Position.Y + (if isCylinder then size.X else size.Y) / 2
		local reach = if isCylinder then size.Y / 2 else math.max(size.X, size.Z) / 2
		local dx, dz = origin.X - frame.Position.X, origin.Z - frame.Position.Z
		if dx * dx + dz * dz <= reach * reach and top <= origin.Y and (not bestTop or top > bestTop) then
			best, bestTop = part, top
		end
	end
	return best and { Instance = best, Position = roblox.Vector3.new(origin.X, bestTop, origin.Z) } or nil
end

-- Loading the place --------------------------------------------------------------
local function adopt(real)
	local item = wrap(real)
	for name, value in real:GetAttributes() do
		raw(item, "attributes")[name] = value
	end
	for _, child in real:GetChildren() do
		local wrapped = adopt(child)
		rawset(wrapped, "parent", item)
		table.insert(raw(item, "children"), wrapped)
	end
	if real:IsA("Model") and real.PrimaryPart then
		raw(item, "values").PrimaryPart = item:FindFirstChild(real.PrimaryPart.Name)
	end
	return item
end

-- DataStores ------------------------------------------------------------------------
H.stores = {} -- what Roblox has saved: H.stores[store name][key]
H.storeFails = false -- set to true to pretend Roblox is having problems
H.storeCalls = 0
local serde = require("@lune/serde")
local function asSaved(value) -- real DataStores keep JSON, so anything JSON can't hold is an error
	assert(type(value) == "table" or type(value) == "number" or type(value) == "string", "Can't save this kind of value")
	return serde.decode("json", serde.encode("json", value))
end
local function newStore(name)
	H.stores[name] = H.stores[name] or {}
	local saved = H.stores[name]
	local store = {}
	local function request()
		H.storeCalls += 1
		task.wait(0.1)
		if H.storeFails then
			error("DataStore request failed")
		end
	end
	function store.GetAsync(_, key)
		request()
		return saved[key]
	end
	function store.SetAsync(_, key, value)
		request()
		saved[key] = asSaved(value)
	end
	function store.UpdateAsync(_, key, transform)
		request()
		local result = transform(if saved[key] ~= nil then asSaved(saved[key]) else nil)
		if result ~= nil then
			saved[key] = asSaved(result)
		end
		return result
	end
	function store.GetSortedAsync(_, ascending, size)
		request()
		local list = {}
		for key, value in saved do
			table.insert(list, { key = key, value = value })
		end
		table.sort(list, function(a, b)
			return a.value > b.value
		end)
		return { GetCurrentPage = function()
			return table.move(list, 1, math.min(size, #list), 1, {})
		end }
	end
	return store
end
function methods.GetDataStore(_, name)
	if H.studio and H.storeFails then
		error("You must publish this place to the web to access DataStore.")
	end
	return newStore(name)
end
methods.GetOrderedDataStore = methods.GetDataStore
function methods.IsStudio()
	return H.studio
end
function methods.GenerateGUID()
	H.guid = (H.guid or 0) + 1
	return "session-" .. H.guid
end
H.closers = {}
function methods.BindToClose(_, callback)
	table.insert(H.closers, callback)
end
function methods.GetNameFromUserIdAsync(_, userId)
	return "User" .. userId
end
H.friendships = {}
function methods.IsFriendsWith(self, userId)
	task.wait(0.1)
	return H.friendships[math.min(self.UserId, userId) .. "-" .. math.max(self.UserId, userId)] == true
end
H.kicked = {}
function methods.Kick(self, message)
	H.kicked[self.Name] = message
	H.removePlayer(self)
end

local Random = {}
function Random.new(seed)
	local state = seed or 12345
	local function nextValue()
		state = (state * 1103515245 + 12345) % 2147483648
		return ((state // 8) % 1000003) / 1000003
	end
	for _ = 1, 5 do
		nextValue()
	end
	return {
		NextNumber = function(_, low, high)
			local value = nextValue()
			return if low then low + value * (high - low) else value
		end,
		NextInteger = function(_, low, high)
			return low + math.floor(nextValue() * (high - low + 1))
		end,
	}
end

function H.clock()
	return now
end
function H.load(path)
	H.place = roblox.deserializePlace(fs.readFile(path))
	H.game = adopt(H.place)
	local game = H.game
	function methods.GetService(self, name)
		local service = self:FindFirstChild(name)
		if not service then
			service = adopt(H.place:GetService(name))
			rawset(service, "parent", game)
			table.insert(raw(game, "children"), service)
		end
		return service
	end
	local workspace = game:GetService("Workspace")
	workspace.CurrentCamera = H.new("Camera")
	workspace.CurrentCamera.CFrame = roblox.CFrame.new(0, 20, 40)
	workspace.Terrain = H.new("Folder")
	local input = game:GetService("UserInputService")
	input.MouseEnabled, input.GamepadEnabled = true, false
end

function H.new(class, parent)
	local item = wrap(roblox.Instance.new(class))
	if parent then
		item.Parent = parent
	end
	return item
end

H.output = {}
local function newMachine()
	local cache = {}
	local machine = {}
	local function environment(script)
		local env = {
			game = H.game,
			script = script,
			task = task,
			Random = Random,
			TweenInfo = { new = function(...)
				return { ... }
			end },
			Instance = { new = H.new },
			os = { clock = function()
				return now
			end, time = function()
				return H.startTime + math.floor(now)
			end },
			DateTime = { fromUniversalTime = function(year, month, day, hour)
				return { UnixTimestamp = os.time({ year = year, month = month, day = day, hour = hour or 0 }) }
			end },
			warn = function(...)
				table.insert(H.output, "WARN " .. table.concat({ ... }, " "))
			end,
			print = function(...)
				table.insert(H.output, table.concat({ ... }, " "))
			end,
			require = function(module)
				return machine.require(module)
			end,
		}
		for name, value in roblox do
			if env[name] == nil and name ~= "Instance" then
				env[name] = value
			end
		end
		return env
	end
	function machine.run(script)
		local bytecode = luau.compile(script.Source, { debugLevel = 2 })
		return luau.load(bytecode, { debugName = script.Name, environment = environment(script) })()
	end
	function machine.require(module)
		assert(module:IsA("ModuleScript"), "require needs a ModuleScript")
		local entry = cache[module]
		if not entry then
			entry = { loading = true }
			cache[module] = entry
			entry.value = machine.run(module)
			entry.loading = false
		end
		assert(not entry.loading, "Modules require each other in a circle: " .. module.Name)
		return entry.value
	end
	return machine
end
H.newMachine = newMachine

function H.refreshRayParts()
	H.rayParts = {}
	for _, item in H.game:GetService("Workspace").Map:GetDescendants() do
		if item:IsA("BasePart") and item.CanQuery then
			table.insert(H.rayParts, item)
		end
	end
end

-- Moves time forward, one frame after another.
function H.step(seconds, frame)
	frame = frame or 1 / 30
	local run = H.game:GetService("RunService")
	local target = now + seconds
	while now < target - 1e-9 do
		now += frame
		runDue()
		signalOf(run, "RenderStepped"):Fire(frame)
		signalOf(run, "Heartbeat"):Fire(frame)
	end
end

function H.addPlayer(name, position, userId)
	local player = H.new("Player")
	player.Name = name
	H.nextUserId = (H.nextUserId or 1000) + 1
	player.UserId = userId or H.nextUserId
	local gui = H.new("PlayerGui", player)
	H.spawnCharacter(player, position, true)
	player.Parent = H.game:GetService("Players")
	signalOf(H.game:GetService("Players"), "PlayerAdded"):Fire(player)
	return player, gui
end
function H.spawnCharacter(player, position, quiet)
	local character = H.new("Model")
	character.Name = player.Name
	local root = H.new("Part", character)
	root.Name = "HumanoidRootPart"
	root.Size = roblox.Vector3.new(2, 2, 1)
	root.CFrame = roblox.CFrame.new(position or roblox.Vector3.new(0, 3, 0))
	character.PrimaryPart = root
	local humanoid = H.new("Humanoid", character)
	humanoid.HipHeight = 2
	humanoid.RigType = roblox.Enum.HumanoidRigType.R15
	humanoid.Health = 100
	character.Parent = H.game:GetService("Workspace")
	player.Character = character
	if not quiet then
		signalOf(player, "CharacterAdded"):Fire(character)
	end
	return character
end
function H.removePlayer(player)
	if not player.Parent then
		return
	end
	player.Parent = nil
	signalOf(H.game:GetService("Players"), "PlayerRemoving"):Fire(player)
end

H.server = newMachine()
function H.startServer()
	task.spawn(H.server.run, H.game:GetService("ServerScriptService").PetEmpireServer.GameServer)
	H.refreshRayParts()
end

-- Starts the client scripts for one player on a screen of the given size.
function H.startClient(player, gui, width, height)
	H.localPlayer = player
	H.game:GetService("Players").LocalPlayer = player
	H.client = newMachine()
	local screen = H.game:GetService("StarterGui").PetEmpireUI:Clone()
	screen.AbsoluteSize = roblox.Vector2.new(width, height)
	screen.Parent = gui
	local world = H.game:GetService("StarterPlayer").StarterPlayerScripts.PetEmpireClient
	task.spawn(H.client.run, world.WorldClient)
	task.spawn(H.client.run, screen.UIClient)
	return screen
end

H.roblox = roblox
H.raw = function(item)
	return raw(item, "real")
end
return H
