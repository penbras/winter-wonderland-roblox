-- Winter Wonderland: Sadie's elf village
-- Put this in ONE Script inside ServerScriptService, then press Play.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

---------------------------------------------------------------- Easy settings (change these!)
local CANDY_PER_TOY = 10
local MAX_TOYS = 5
local REINDEER_PRICE = 30
local UPGRADE_PRICES = { 40, 80 } -- house level 1 -> 2, then 2 -> 3

---------------------------------------------------------------- Glitchless (performance, errors, what gets played)
-- Needs the Glitchless module in ReplicatedStorage and Game Settings > Security > Allow HTTP Requests.
-- The game still works without the module. Never send player names or user IDs.
local Glitchless
local glitchlessModule = ReplicatedStorage:FindFirstChild("Glitchless")
if glitchlessModule then
	Glitchless = require(glitchlessModule)
	Glitchless.init({
		service = "winter-wonderland",
		clientToken = "gl_pub_akjC_Bfk0dv9OsEnL7cY_x9X", -- public, can only send data
	})
else
	warn("Glitchless module not found in ReplicatedStorage, so nothing is being measured.")
end

local function track(player, name, attrs)
	if Glitchless then
		Glitchless.track(player, name, attrs)
	end
end

local function count(player, name)
	if Glitchless then
		Glitchless.count(player, name)
	end
end

-- Records a first-time-this-visit step, to see how far players get.
local reached = setmetatable({}, { __mode = "k" }) -- [player] = { [step] = true }
local function milestone(player, step)
	reached[player] = reached[player] or {}
	if not reached[player][step] then
		reached[player][step] = true
		track(player, step)
	end
end

---------------------------------------------------------------- Building helpers
local village = Instance.new("Folder")
village.Name = "WinterVillage"
village.Parent = workspace

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function block(parent, name, size, position, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.Parent = parent
	return part
end

local function sign(part, text)
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromOffset(220, 50)
	board.StudsOffset = Vector3.new(0, 4, 0)
	board.MaxDistance = 120
	board.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.2
	label.BackgroundColor3 = rgb(255, 255, 255)
	label.TextColor3 = rgb(20, 40, 90)
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.Text = text
	label.Parent = board
	return label
end

local function button(part, text, onPress)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = text
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(onPress)
	return prompt
end

local function say(player, text)
	local playerGui = player:FindFirstChild("PlayerGui")
	if not playerGui then
		return
	end
	local old = playerGui:FindFirstChild("Message")
	if old then
		old:Destroy()
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "Message"
	gui.ResetOnSpawn = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.7, 0.1)
	label.Position = UDim2.fromScale(0.15, 0.12)
	label.BackgroundColor3 = rgb(255, 255, 255)
	label.TextColor3 = rgb(20, 40, 90)
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.Text = text
	label.Parent = gui
	gui.Parent = playerGui
	task.delay(4, function()
		gui:Destroy()
	end)
end

---------------------------------------------------------------- The village
block(village, "Snow", Vector3.new(300, 1, 300), Vector3.new(0, -0.4, 0), rgb(245, 250, 255), Enum.Material.Snow)

if not workspace:FindFirstChildWhichIsA("SpawnLocation", true) then
	local spawnPad = Instance.new("SpawnLocation")
	spawnPad.Size = Vector3.new(8, 1, 8)
	spawnPad.Position = Vector3.new(0, 0.5, 0)
	spawnPad.Anchored = true
	spawnPad.Parent = village
end

for i = 1, 24 do
	local angle = i / 24 * math.pi * 2
	local x, z = math.cos(angle) * 125, math.sin(angle) * 125
	block(village, "Trunk", Vector3.new(2, 6, 2), Vector3.new(x, 3, z), rgb(110, 75, 50), Enum.Material.Wood)
	for layer = 0, 2 do
		local width = 12 - layer * 3
		block(village, "Leaves", Vector3.new(width, 3, width), Vector3.new(x, 7 + layer * 3, z), rgb(30, 110, 65))
	end
end

Lighting.ClockTime = 16.5

local sky = block(village, "SnowCloud", Vector3.new(200, 1, 200), Vector3.new(0, 60, 0), rgb(255, 255, 255))
sky.Transparency = 1
sky.CanCollide = false
sky.CanQuery = false
local snow = Instance.new("ParticleEmitter")
snow.EmissionDirection = Enum.NormalId.Bottom
snow.Rate = 150
snow.Lifetime = NumberRange.new(10)
snow.Speed = NumberRange.new(6)
snow.Size = NumberSequence.new(0.3)
snow.Parent = sky

---------------------------------------------------------------- Player data
local store
pcall(function()
	store = DataStoreService:GetDataStore("SadieVillage_v1")
end)

local state = {} -- [player] = { candy, toys, level, hasReindeer, plot, pet, canSave }

local function describe(player)
	local data = state[player]
	if Glitchless and data then
		Glitchless.setProperties(player, {
			house = ({ "cottage", "gingerbread", "castle" })[data.level],
			has_reindeer = data.hasReindeer,
		})
	end
end

local function refresh(player)
	local data = state[player]
	local stats = player:FindFirstChild("leaderstats")
	if data and stats then
		stats["Candy Canes"].Value = data.candy
		stats.Toys.Value = data.toys
	end
end

local function save(player)
	local data = state[player]
	-- Never save if loading failed, so old progress is not erased.
	if not (data and data.canSave) then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync("player_" .. player.UserId, {
			candy = data.candy,
			level = data.level,
			hasReindeer = data.hasReindeer,
		})
	end)
	if not ok then
		warn("Could not save: " .. tostring(err))
	end
end

---------------------------------------------------------------- Workshop and Santa
local bench = block(village, "ToyWorkshop", Vector3.new(10, 4, 5), Vector3.new(-25, 2, -20), rgb(170, 45, 45), Enum.Material.Wood)
sign(bench, "Elf Toy Workshop")
button(bench, "Make a toy", function(player)
	local data = state[player]
	if not data then
		return
	end
	if data.toys >= MAX_TOYS then
		track(player, "bag_full")
		say(player, "Your bag is full! Take the toys to Santa.")
		return
	end
	data.toys += 1
	count(player, "toy_made")
	milestone(player, "first_toy")
	refresh(player)
	say(player, "You made a toy!")
end)

local santa = block(village, "Santa", Vector3.new(4, 6, 3), Vector3.new(25, 3, -20), rgb(200, 30, 40))
block(village, "SantaHead", Vector3.new(3, 3, 3), Vector3.new(25, 7.5, -20), rgb(240, 200, 170))
block(village, "SantaBeard", Vector3.new(3.2, 1.6, 0.5), Vector3.new(25, 6.8, -18.4), rgb(255, 255, 255))
block(village, "SantaHat", Vector3.new(3.2, 1.2, 3.2), Vector3.new(25, 9.6, -20), rgb(200, 30, 40))
sign(santa, "Santa")
button(santa, "Give toys", function(player)
	local data = state[player]
	if not data then
		return
	end
	if data.toys == 0 then
		track(player, "santa_empty_bag")
		say(player, "Ho ho ho! Make a toy at the workshop first.")
		return
	end
	local earned = data.toys * CANDY_PER_TOY
	data.candy += earned
	track(player, "toys_delivered", { toys = data.toys, candy = earned })
	milestone(player, "first_delivery")
	data.toys = 0
	refresh(player)
	say(player, "Thank you! You got " .. earned .. " candy canes!")
end)

---------------------------------------------------------------- Reindeer pet
local function makeReindeer()
	local model = Instance.new("Model")
	model.Name = "Reindeer"
	local brown, dark = rgb(150, 100, 60), rgb(90, 60, 35)
	local function piece(name, size, offset, color)
		local part = block(model, name, size, offset, color)
		part.CanCollide = false
		part.CanQuery = false
		return part
	end
	model.PrimaryPart = piece("Body", Vector3.new(1.6, 1.4, 2.6), Vector3.new(0, 1.7, 0), brown)
	piece("Head", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 2.8, -1.6), brown)
	piece("Nose", Vector3.new(0.4, 0.4, 0.4), Vector3.new(0, 2.7, -2.35), rgb(230, 30, 30)).Material = Enum.Material.Neon
	for _, x in { -0.5, 0.5 } do
		piece("Antler", Vector3.new(0.2, 1.2, 0.2), Vector3.new(x, 3.9, -1.5), dark)
		piece("AntlerTip", Vector3.new(0.7, 0.2, 0.2), Vector3.new(x * 1.5, 4.2, -1.5), dark)
		for _, z in { -0.9, 0.9 } do
			piece("Leg", Vector3.new(0.35, 1.1, 0.35), Vector3.new(x, 0.55, z), dark)
		end
	end
	-- Move the model's pivot to the ground between its feet.
	model.PrimaryPart.PivotOffset = CFrame.new(0, -1.7, 0)
	return model
end

local function givePet(player)
	local data = state[player]
	if data.pet then
		return
	end
	data.pet = makeReindeer()
	data.pet:PivotTo(CFrame.new(0, 0, 6))
	data.pet.Parent = village
end

local shop = block(village, "PetShop", Vector3.new(8, 3, 4), Vector3.new(0, 1.5, -35), rgb(50, 130, 80), Enum.Material.Wood)
sign(shop, "Reindeer: " .. REINDEER_PRICE .. " candy canes")
button(shop, "Get a reindeer", function(player)
	local data = state[player]
	if not data then
		return
	end
	if data.hasReindeer then
		say(player, "Your reindeer already loves you!")
	elseif data.candy < REINDEER_PRICE then
		track(player, "not_enough_candy", { item = "reindeer", short = REINDEER_PRICE - data.candy })
		say(player, "You need " .. (REINDEER_PRICE - data.candy) .. " more candy canes.")
	else
		data.candy -= REINDEER_PRICE
		data.hasReindeer = true
		givePet(player)
		track(player, "reindeer_bought", { price = REINDEER_PRICE })
		describe(player)
		refresh(player)
		save(player)
		say(player, "You got a reindeer!")
	end
end)

RunService.Heartbeat:Connect(function(dt)
	for player, data in state do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if data.pet and root then
			local spot = (root.CFrame * CFrame.new(4, 0, 4)).Position
			local ground = Vector3.new(spot.X, root.Position.Y - 3, spot.Z)
			local goal = CFrame.new(ground) * root.CFrame.Rotation
			local current = data.pet:GetPivot()
			if (current.Position - ground).Magnitude > 60 then
				data.pet:PivotTo(goal) -- catch up after respawning
			else
				data.pet:PivotTo(current:Lerp(goal, math.min(dt * 5, 1)))
			end
		end
	end
end)

---------------------------------------------------------------- Elf houses
local plots = {}
for i = 1, 8 do
	local column = (i - 1) % 4
	local row = math.floor((i - 1) / 4)
	plots[i] = { position = Vector3.new(-60 + column * 40, 0, 30 + row * 40), owner = nil, folder = nil }
end

local HOUSE_NAMES = { "Cozy Cottage", "Gingerbread House", "Candy Castle" }
local WALL_COLORS = { rgb(160, 110, 70), rgb(190, 120, 60), rgb(240, 150, 180) }

local upgrade -- defined below

local function buildHouse(player)
	local data = state[player]
	local plot = data.plot
	if plot.folder then
		plot.folder:Destroy()
	end
	local house = Instance.new("Folder")
	house.Name = player.Name .. "House"
	house.Parent = village
	plot.folder = house

	local level = data.level
	local base = plot.position
	local width = 12 + level * 4
	local height = 7 + level * 2
	local half = width / 2
	local color = WALL_COLORS[level]
	local function at(x, y, z)
		return base + Vector3.new(x, y, z)
	end

	block(house, "Floor", Vector3.new(width, 0.4, width), at(0, 0.3, 0), rgb(200, 170, 130), Enum.Material.WoodPlanks)
	block(house, "BackWall", Vector3.new(width, height, 1), at(0, height / 2, half), color)
	block(house, "LeftWall", Vector3.new(1, height, width), at(-half, height / 2, 0), color)
	block(house, "RightWall", Vector3.new(1, height, width), at(half, height / 2, 0), color)
	-- Front wall has a doorway in the middle, facing the village.
	local side = (width - 6) / 2
	block(house, "FrontLeft", Vector3.new(side, height, 1), at(-3 - side / 2, height / 2, -half), color)
	block(house, "FrontRight", Vector3.new(side, height, 1), at(3 + side / 2, height / 2, -half), color)
	block(house, "Roof", Vector3.new(width + 3, 1.5, width + 3), at(0, height + 0.75, 0), rgb(250, 250, 255), Enum.Material.Snow)
	block(house, "ElfBed", Vector3.new(3, 1.2, 5), at(-half + 2.5, 1.1, half - 3.5), rgb(60, 140, 90), Enum.Material.Fabric)

	if level >= 2 then
		block(house, "Chimney", Vector3.new(2.5, 4, 2.5), at(half - 3, height + 3.5, half - 3), rgb(150, 60, 50), Enum.Material.Brick)
		block(house, "Table", Vector3.new(4, 2, 3), at(half - 3.5, 1.5, 2), rgb(120, 80, 50), Enum.Material.Wood)
	end
	if level >= 3 then
		for x = -half, half, 4 do
			local bulb = block(house, "Light", Vector3.new(0.8, 0.8, 0.8), at(x, height - 0.5, -half - 0.8), rgb(255, 220, 90), Enum.Material.Neon)
			bulb.CanCollide = false
		end
		block(house, "Tower", Vector3.new(6, 6, 6), at(0, height + 4.5, 0), color)
		block(house, "TowerRoof", Vector3.new(8, 1.5, 8), at(0, height + 8.25, 0), rgb(200, 30, 40))
	end

	local post = block(house, "Mailbox", Vector3.new(1.5, 3, 1.5), at(6, 1.5, -half - 3), rgb(40, 90, 170))
	sign(post, player.DisplayName .. "'s " .. HOUSE_NAMES[level])
	local price = UPGRADE_PRICES[level]
	if price then
		button(post, "Upgrade (" .. price .. " candy canes)", upgrade(player))
	end
end

function upgrade(owner)
	return function(player)
		local data = state[player]
		if not data or player ~= owner then
			track(player, "wrong_house")
			say(player, "This is a friend's house. Find yours!")
			return
		end
		local price = UPGRADE_PRICES[data.level]
		if not price then
			return
		end
		if data.candy < price then
			track(player, "not_enough_candy", { item = "house", short = price - data.candy })
			say(player, "You need " .. (price - data.candy) .. " more candy canes.")
			return
		end
		data.candy -= price
		data.level += 1
		track(player, "house_upgraded", { house = HOUSE_NAMES[data.level], price = price })
		describe(player)
		buildHouse(player)
		refresh(player)
		save(player)
		say(player, "Wow! Your house got bigger!")
	end
end

---------------------------------------------------------------- Joining and leaving
local function join(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { "Candy Canes", "Toys" } do
		local value = Instance.new("IntValue")
		value.Name = name
		value.Parent = stats
	end
	stats.Parent = player

	local saved
	local ok = store ~= nil and pcall(function()
		saved = store:GetAsync("player_" .. player.UserId)
	end)
	if not player.Parent then
		return -- left while loading
	end
	-- True if this player has saved progress from an earlier visit.
	local returning = saved ~= nil
	saved = saved or {}

	local data = {
		candy = saved.candy or 0,
		toys = 0,
		level = math.clamp(saved.level or 1, 1, 3),
		hasReindeer = saved.hasReindeer == true,
		canSave = ok,
	}
	state[player] = data
	describe(player)
	if Glitchless and ok then
		Glitchless.setProperties(player, { returning = returning })
	end
	refresh(player)

	for _, plot in plots do
		if not plot.owner then
			plot.owner = player
			data.plot = plot
			buildHouse(player)
			break
		end
	end
	if not data.plot then
		track(player, "no_house_free")
	end
	if data.hasReindeer then
		givePet(player)
	end
	say(player, data.plot and "Welcome! Make toys for Santa." or "All houses are full, but you can still make toys!")
end

local function leave(player)
	local data = state[player]
	if not data then
		return
	end
	save(player)
	if data.pet then
		data.pet:Destroy()
	end
	if data.plot then
		if data.plot.folder then
			data.plot.folder:Destroy()
		end
		data.plot.folder = nil
		data.plot.owner = nil
	end
	state[player] = nil
end

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(leave)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end

game:BindToClose(function()
	for player in state do
		save(player)
	end
end)
