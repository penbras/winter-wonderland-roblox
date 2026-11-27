-- Winter Wonderland shop config (ModuleScript in ServerScriptService).
-- Replace every id = 0 with the real Pass / Developer Product ID from Creator Hub.
-- Entries with id = 0 are ignored, so the game runs safely before IDs are set.

local ShopConfig = {}

ShopConfig.Passes = {
    NorthPoleClub = { id = 0, name = "North Pole Club", walkSpeedBonus = 4 },
    ExtraWorkbench = { id = 0, name = "Extra Workbench" },
    SleighRide = { id = 0, name = "Sleigh Ride" },
}

ShopConfig.Products = {
    CandyCaneBoost = { id = 0, name = "Candy-Cane Boost", durationSeconds = 600, multiplier = 2 },
    FinishOrder = { id = 0, name = "Finish This Order" },
    MaterialRestock = { id = 0, name = "Material Restock", amount = 25 },
}

-- Skins are fixed items (no random boxes). Sell each as a Pass.
ShopConfig.Skins = {
    GingerbreadElf = { id = 0, name = "Gingerbread Elf", category = "Outfit" },
    IceBlueElf = { id = 0, name = "Ice-Blue Night Elf", category = "Outfit" },
    HeadElfCoat = { id = 0, name = "Gold Head Elf Coat", category = "Outfit" },
    PenguinPet = { id = 0, name = "Penguin Pal", category = "Pet" },
    CandySleigh = { id = 0, name = "Candy Sleigh", category = "Sleigh" },
}

return ShopConfig
