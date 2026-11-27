-- Winter Wonderland shop logic (Script in ServerScriptService).

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local DataStoreService = game:GetService("DataStoreService")
local ServerScriptService = game:GetService("ServerScriptService")

local ShopConfig = require(ServerScriptService:WaitForChild("ShopConfig"))
local receiptStore = DataStoreService:GetDataStore("ReceiptsV1")

local ownedCache = {}

local function ownsPass(player, passId)
    if passId == 0 then
        return false
    end
    local cache = ownedCache[player.UserId]
    if cache and cache[passId] ~= nil then
        return cache[passId]
    end
    local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, passId)
    if not ok then
        warn("Pass check failed for " .. player.Name)
        return false
    end
    ownedCache[player.UserId] = ownedCache[player.UserId] or {}
    ownedCache[player.UserId][passId] = owns
    return owns
end

local function applyPassPerks(player)
    local club = ShopConfig.Passes.NorthPoleClub
    local isMember = ownsPass(player, club.id)
    player:SetAttribute("IsNorthPoleClub", isMember)
    player:SetAttribute("HasExtraWorkbench", ownsPass(player, ShopConfig.Passes.ExtraWorkbench.id))
    player:SetAttribute("HasSleighRide", ownsPass(player, ShopConfig.Passes.SleighRide.id))

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid and isMember then
        humanoid.WalkSpeed = 16 + club.walkSpeedBonus
    end
end

local function onPlayerAdded(player)
    applyPassPerks(player)
    player.CharacterAdded:Connect(function()
        task.wait()
        applyPassPerks(player)
    end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
    task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
    ownedCache[player.UserId] = nil
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
    if wasPurchased then
        ownedCache[player.UserId] = ownedCache[player.UserId] or {}
        ownedCache[player.UserId][passId] = true
        applyPassPerks(player)
    end
end)

-- Developer product handlers. Return true only when the item was granted.
local handlers = {}

local boost = ShopConfig.Products.CandyCaneBoost
if boost.id ~= 0 then
    handlers[boost.id] = function(player)
        local expires = os.time() + boost.durationSeconds
        player:SetAttribute("BoostMultiplier", boost.multiplier)
        player:SetAttribute("BoostExpires", expires)
        task.delay(boost.durationSeconds, function()
            if player.Parent and player:GetAttribute("BoostExpires") == expires then
                player:SetAttribute("BoostMultiplier", 1)
                player:SetAttribute("BoostExpires", 0)
            end
        end)
        return true
    end
end

local finish = ShopConfig.Products.FinishOrder
if finish.id ~= 0 then
    handlers[finish.id] = function(player)
        local credits = player:GetAttribute("FinishOrderCredits") or 0
        player:SetAttribute("FinishOrderCredits", credits + 1)
        return true
    end
end

local restock = ShopConfig.Products.MaterialRestock
if restock.id ~= 0 then
    handlers[restock.id] = function(player)
        local current = player:GetAttribute("Materials") or 0
        player:SetAttribute("Materials", current + restock.amount)
        return true
    end
end

MarketplaceService.ProcessReceipt = function(info)
    local key = info.PlayerId .. "_" .. info.PurchaseId

    local ok, alreadyDone = pcall(receiptStore.GetAsync, receiptStore, key)
    if not ok then
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end
    if alreadyDone then
        return Enum.ProductPurchaseDecision.PurchaseGranted
    end

    local player = Players:GetPlayerByUserId(info.PlayerId)
    if not player then
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end

    local handler = handlers[info.ProductId]
    if not handler then
        warn("No handler for product " .. tostring(info.ProductId))
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end

    local handled, granted = pcall(handler, player)
    if not handled or not granted then
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end

    local saved = pcall(receiptStore.SetAsync, receiptStore, key, true)
    if not saved then
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end
    return Enum.ProductPurchaseDecision.PurchaseGranted
end
