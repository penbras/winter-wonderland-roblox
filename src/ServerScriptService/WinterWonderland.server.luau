-- Winter Wonderland: Sadie's elf village
-- Put this in ONE Script inside ServerScriptService, then press Play.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

---------------------------------------------------------------- Easy settings (change these!)
local CANDY_PER_TOY = 10
local MAX_TOYS = 5
local REINDEER_PRICE = 30
local UPGRADE_PRICES = { 40, 80 } -- house level 1 -> 2, then 2 -> 3
-- Golden Reindeer game pass (sold for Robux). Put the Pass ID from Creator Hub here.
-- While it is 0, the golden stall is not built and nothing is sold.
local GOLDEN_PASS_ID = 2098627443
local PASS_RECHECK_SECONDS = 60 -- also removes the perk when a free trial ends
local ELF_NAMES = { "Jingle", "Tinsel", "Sprinkles" } -- one more elf moves in with each house level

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

local state = {} -- [player] = { candy, toys, level, hasReindeer, golden, owned, bought, plot, pet, petKind, canSave }

local function describe(player)
	local data = state[player]
	if Glitchless and data then
		Glitchless.setProperties(player, {
			house = ({ "cottage", "gingerbread", "castle" })[data.level],
			has_reindeer = data.hasReindeer,
			has_golden_reindeer = data.golden,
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

-- Saving rules: every save and load is retried, and only one server at a time
-- may save a player's progress ("lock"), so hopping servers can't lose or copy it.
local SAVE_VERSION = 1
local AUTOSAVE_SECONDS = 60
local LOCK_STALE_SECONDS = 150 -- a lock this old belongs to a server that crashed

local savesRunning = 0 -- so a shutting-down server waits for every save to finish

local function keyFor(player)
	return "player_" .. player.UserId
end

-- Calls fn up to `tries` times, waiting longer after each failure.
local function withRetry(tries, fn)
	local delaySeconds = 1
	for attempt = 1, tries do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn("Saving/loading try " .. attempt .. " of " .. tries .. " failed: " .. tostring(result))
		if attempt < tries then
			task.wait(delaySeconds)
			delaySeconds = math.min(delaySeconds * 2, 8)
		end
	end
	return false, nil
end

-- Loads saved progress and marks it as being used by this server.
-- Returns "ok", "busy" (another server is still saving it) or "failed", plus the saved table.
local function loadData(player)
	if not store then
		return "failed", nil
	end
	local saved, busy
	for attempt = 1, 5 do
		local ok = withRetry(3, function()
			return store:UpdateAsync(keyFor(player), function(old)
				saved = old
				local lock = old and old.lock
				if lock and lock.server ~= game.JobId and os.time() - (lock.time or 0) < LOCK_STALE_SECONDS then
					busy = true
					return nil -- don't change anything
				end
				busy = false
				local claimed = table.clone(old or {})
				claimed.version = SAVE_VERSION
				claimed.lock = { server = game.JobId, time = os.time() }
				return claimed
			end)
		end)
		if not ok then
			return "failed", nil
		end
		if not busy then
			return "ok", saved
		end
		if attempt < 5 then
			task.wait(3) -- the last server is probably still saving
			if not player.Parent then
				return "failed", nil
			end
		end
	end
	return "busy", saved
end

-- Saves the player's progress. release = true lets another server load it next.
local function saveData(player, data, release)
	-- Never save if loading failed, so old progress is not erased.
	if not (store and data and data.canSave) or data.released then
		return
	end
	if release then
		data.released = true
	end
	savesRunning += 1
	local ok = withRetry(3, function()
		return store:UpdateAsync(keyFor(player), function(old)
			local lock = old and old.lock
			if lock and lock.server ~= game.JobId then
				return nil -- another server has newer progress; don't overwrite it
			end
			if data.released and not release then
				return nil -- a final save already ran
			end
			return {
				version = SAVE_VERSION,
				candy = data.candy,
				level = data.level,
				hasReindeer = data.hasReindeer,
				lock = (not release) and { server = game.JobId, time = os.time() } or nil,
			}
		end)
	end)
	savesRunning -= 1
	if not ok then
		warn("Could not save progress for player " .. player.UserId)
	end
end

local function save(player)
	task.spawn(saveData, player, state[player], false)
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
local function makeReindeer(golden)
	local model = Instance.new("Model")
	model.Name = golden and "GoldenReindeer" or "Reindeer"
	local brown, dark = rgb(150, 100, 60), rgb(90, 60, 35)
	if golden then
		brown, dark = rgb(255, 200, 60), rgb(190, 135, 30)
	end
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
	if golden then
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = rgb(255, 230, 120)
		sparkles.Parent = model.PrimaryPart
	end
	-- Move the model's pivot to the ground between its feet.
	model.PrimaryPart.PivotOffset = CFrame.new(0, -1.7, 0)
	return model
end

-- Shows the right reindeer: golden (game pass), brown (candy canes) or none.
local function updatePet(player)
	local data = state[player]
	local kind = (data.golden and "golden") or (data.hasReindeer and "brown") or nil
	if data.petKind == kind then
		return
	end
	if data.pet then
		data.pet:Destroy()
		data.pet = nil
	end
	data.petKind = kind
	if kind then
		data.pet = makeReindeer(kind == "golden")
		data.pet:PivotTo(CFrame.new(0, 0, 6))
		data.pet.Parent = village
	end
end

local function setGolden(player, golden)
	local data = state[player]
	if data and data.golden ~= golden then
		data.golden = golden
		updatePet(player)
		describe(player)
	end
end

-- Asks Roblox about the pass. Returns nil if the check failed.
-- info.Active: can use it now (bought or free trial). info.Owned: actually bought.
local function passInfo(player)
	local ok, info = pcall(function()
		return MarketplaceService:GetPassOwnershipAsync(player, GOLDEN_PASS_ID)
	end)
	if not ok then
		warn("Could not check the Golden Reindeer pass: " .. tostring(info))
		return nil
	end
	return info
end

local function checkPass(player)
	if GOLDEN_PASS_ID == 0 then
		return
	end
	local info = passInfo(player)
	local data = state[player]
	if info and data then
		data.owned = info.Owned == true
		-- "bought" covers a purchase this visit that Roblox has not caught up with yet.
		setGolden(player, data.bought == true or info.Active == true)
	end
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
	elseif data.golden then
		-- Don't charge candy canes for a reindeer that would stay hidden.
		say(player, "Your golden reindeer is already with you!")
	elseif data.candy < REINDEER_PRICE then
		track(player, "not_enough_candy", { item = "reindeer", short = REINDEER_PRICE - data.candy })
		say(player, "You need " .. (REINDEER_PRICE - data.candy) .. " more candy canes.")
	else
		data.candy -= REINDEER_PRICE
		data.hasReindeer = true
		updatePet(player)
		track(player, "reindeer_bought", { price = REINDEER_PRICE })
		describe(player)
		refresh(player)
		save(player)
		say(player, "You got a reindeer!")
	end
end)

---------------------------------------------------------------- Golden Reindeer game pass
if GOLDEN_PASS_ID ~= 0 then
	local stall = block(village, "GoldenStall", Vector3.new(8, 3, 4), Vector3.new(18, 1.5, -2), rgb(255, 200, 60), Enum.Material.Wood)
	local label = sign(stall, "Golden Reindeer (Robux)")
	local price -- in Robux, as Roblox reports it

	local function loadPrice()
		local ok, product = pcall(function()
			return MarketplaceService:GetProductInfo(GOLDEN_PASS_ID, Enum.InfoType.GamePass)
		end)
		if ok then
			price = product.PriceInRobux
			if price then
				label.Text = "Golden Reindeer: " .. price .. " Robux"
			end
		end
	end
	task.spawn(loadPrice)

	button(stall, "Get the Golden Reindeer", function(player)
		local data = state[player]
		if not data then
			return
		end
		if data.owned or data.bought then
			say(player, "Your golden reindeer already loves you!")
			return
		end
		track(player, "golden_stall_used")
		MarketplaceService:PromptGamePassPurchase(player, GOLDEN_PASS_ID)
	end)

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
		if passId ~= GOLDEN_PASS_ID or not wasPurchased then
			return
		end
		-- This event alone is not proof: it also fires for free trials, so ask Roblox.
		local info
		for _ = 1, 3 do
			info = passInfo(player)
			if info and (info.Owned or info.Active) then
				break
			end
			task.wait(2)
		end
		local data = state[player]
		if not (info and data and (info.Owned or info.Active)) then
			return
		end
		if info.Owned and not data.bought then
			data.bought = true
			if not price then
				loadPrice()
			end
			-- Only a real purchase counts as revenue. Studio test purchases are marked sandbox.
			track(player, "purchase", {
				item = "golden_reindeer",
				amount = price,
				currency = "ROBUX",
				sandbox = RunService:IsStudio() or nil,
			})
		end
		setGolden(player, true)
		say(player, "You got the Golden Reindeer!")
	end)

	task.spawn(function()
		while true do
			task.wait(PASS_RECHECK_SECONDS)
			for player in state do
				task.spawn(checkPass, player)
			end
		end
	end)
end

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

local ELF_COATS = { rgb(40, 150, 70), rgb(120, 190, 240), rgb(240, 190, 60) }
local ELF_HELLOS = {
	"Thank you for our cozy house!",
	"I love living here!",
	"Let's make more toys for Santa!",
	"Brrr, it's snowy! Good thing we have a house.",
}

-- A little elf who lives in a house. `feet` is where the elf stands.
local function makeElf(parent, name, coat, feet)
	local elf = Instance.new("Model")
	elf.Name = name
	elf.Parent = parent
	local skin = rgb(240, 200, 170)
	local function piece(partName, size, offset, color)
		local part = block(elf, partName, size, feet + offset, color)
		part.CanCollide = false
		return part
	end
	for _, x in { -0.25, 0.25 } do
		piece("Leg", Vector3.new(0.4, 1, 0.4), Vector3.new(x, 0.5, 0), rgb(30, 90, 45))
		piece("Ear", Vector3.new(0.2, 0.5, 0.2), Vector3.new(x * 2.4, 2.8, 0), skin)
	end
	piece("Body", Vector3.new(1.2, 1.2, 0.8), Vector3.new(0, 1.6, 0), coat)
	piece("Belt", Vector3.new(1.25, 0.25, 0.85), Vector3.new(0, 1.3, 0), rgb(40, 30, 20))
	local head = piece("Head", Vector3.new(1, 1, 1), Vector3.new(0, 2.7, 0), skin)
	piece("Hat", Vector3.new(1.1, 0.6, 1.1), Vector3.new(0, 3.5, 0), coat)
	piece("Pompom", Vector3.new(0.5, 0.5, 0.5), Vector3.new(0, 4.05, 0), rgb(255, 255, 255))
	elf.PrimaryPart = head

	local prompt = button(head, "Say hi", function(player)
		say(player, name .. ": " .. ELF_HELLOS[math.random(#ELF_HELLOS)])
	end)
	prompt.ObjectText = name
	prompt.MaxActivationDistance = 8
	return elf
end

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
	-- One elf lives here for each house level, each with a bed.
	for i = 1, level do
		local x = -half + 2.5 + (i - 1) * 4
		block(house, "ElfBed", Vector3.new(3, 1.2, 5), at(x, 1.1, half - 3.5), ELF_COATS[i], Enum.Material.Fabric)
		makeElf(house, ELF_NAMES[i] or "Elf", ELF_COATS[i], at(x, 0.5, half - 8))
	end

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
		say(player, "Wow! Your house got bigger, and " .. (ELF_NAMES[data.level] or "a new elf") .. " moved in!")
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

	local status, saved = loadData(player)
	local ok = status == "ok"
	if not player.Parent then
		-- Left while loading: hand the progress back without changing it.
		if ok then
			saved = saved or {}
			saveData(player, {
				candy = saved.candy or 0,
				level = saved.level or 1,
				hasReindeer = saved.hasReindeer == true,
				canSave = true,
			}, true)
		end
		return
	end
	-- True if this player has saved progress from an earlier visit.
	local returning = saved ~= nil
	saved = saved or {}

	local data = {
		candy = saved.candy or 0,
		toys = 0,
		level = math.clamp(saved.level or 1, 1, 3),
		hasReindeer = saved.hasReindeer == true,
		golden = false, -- never saved: checked with Roblox each visit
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
	updatePet(player)
	task.spawn(checkPass, player)
	local welcome = data.plot and "Welcome! Make toys for Santa." or "All houses are full, but you can still make toys!"
	if status == "busy" then
		welcome = "Your candy canes are still on their way. Rejoin in a minute or two so today's progress saves!"
	elseif status == "failed" and store then
		welcome = "Saving is asleep right now, so today's progress won't be saved. Try again later!"
	end
	say(player, welcome)
end

local function leave(player)
	local data = state[player]
	if not data then
		return
	end
	task.spawn(saveData, player, data, true)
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

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_SECONDS)
		for player, data in state do
			task.spawn(saveData, player, data, false)
		end
	end
end)

-- When the server shuts down, save everyone at once and wait (up to 25 seconds),
-- including saves already started by players leaving.
game:BindToClose(function()
	for player, data in state do
		task.spawn(saveData, player, data, true)
	end
	local started = os.clock()
	while savesRunning > 0 and os.clock() - started < 25 do
		task.wait(0.2)
	end
end)
