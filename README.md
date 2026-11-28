# winter-wonderland-roblox
Winter Wonderland - Roblox Christmas village game: help the elves make toys for Santa

## Start the game
1. Open Roblox Studio on a computer and create a new **Baseplate** place.
2. In Explorer, right-click **ServerScriptService** > Insert Object > **Script**.
3. Delete the text in the new script, then paste in all of `src/ServerScriptService/WinterWonderland.server.luau`.
4. Press **Play**.

### Or sync with Rojo
If Rojo is set up on your computer, you can skip the pasting:
1. Open a terminal in this folder and run `rojo serve`.
2. Open your place in Studio, open the Rojo plugin and click **Connect**.
   The scripts in `src/ServerScriptService` now appear in ServerScriptService and update when the files change.

Rojo adds and updates scripts but does not delete anything already in ServerScriptService.
If an older copy of the village script is there, delete it yourself so the village isn't built twice.

## How to play
1. Make toys at the red Elf Toy Workshop (up to 5 at a time).
2. Give them to Santa for candy canes.
3. Buy a reindeer at the green stall (30 candy canes).
4. Upgrade your elf house at the blue mailbox (40, then 80).
   Each upgrade makes the house bigger and a new elf moves in: Jingle, then Tinsel, then Sprinkles.
   Walk inside and press **E** next to an elf to say hi.
5. The Golden Reindeer at the gold stall is a game pass bought with Robux.

Walk close to something and press **E**, or tap the button on a tablet. Nothing can hurt you or be lost by playing.

## Saving progress
Candy canes, house level and reindeer are saved every minute, after each purchase and when you leave.
Toys in your bag are not saved.
For this to work, publish the place to Roblox. To test saving inside Studio, also turn on
**Game Settings > Security > Enable Studio Access to API Services**.

## Changing the game
Prices, rewards and the elves' names are under "Easy settings" at the top of the script.

## Shop scripts
`ShopConfig.lua` and `ShopService.server.lua` are a separate shop (North Pole Club, skins and more).
Every item there has ID 0, so they do nothing yet and the village works without them.
