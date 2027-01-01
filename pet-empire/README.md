# Pet Empire: Stage 2

A Roblox pet simulator: collect coins, hatch eggs, build a pet team, unlock islands, finish quests and rebirth. Progress is saved once you turn saving on (below).

## Open it

1. Install Roblox Studio from https://create.roblox.com and sign in.
2. Unzip this folder.
3. In Studio, choose **File > Open from File** and pick `PetEmpire.rbxlx`.
4. Press **Play** (or F5). Every script is already in place, so there is nothing to paste.
5. Press **Stop** (Shift+F5) before you edit. Changes made while playing are thrown away.

## Turn on saving

Roblox only saves data for games that are on its website, so do this once:

1. Choose **File > Publish to Roblox** and create the game. Keep it private for now.
2. Open **File > Experience Settings > Security** (called **Game Settings** in some versions).
3. Turn on **Enable Studio Access to API Services**, then press **Save**.
4. Press **Play**. Output should say that saving is ON.

Until then you can still play, but Studio shows "Saving is off in this Studio test" and nothing is kept. Published games always save; the switch is only for testing in Studio. Studio tests use separate saves, so they can't damage real players' progress.

**Already changed the Stage 1 file?** This is a new place file. Copy your edited Config values and any models across; don't replace whole scripts, because most of them have changed.

## Test it in Studio

Open **Window > Output** (or **View > Output**) first. You should see `[PetEmpire] Server ready`, and no red text.

- [ ] You arrive on the plaza facing three eggs, with a Sproutling behind you. (At weekends coins are worth 1.5 times more, so amounts below will be higher.).
- [ ] Walking into a coin adds 6 coins (5 x 1.2 from Sproutling).
- [ ] The goal bar fills up. At 100 coins, open **Eggs** and hatch a Meadow Egg.
- [ ] The odds are visible before you pay.
- [ ] The new pet joins you, and coins are now worth more.
- [ ] **Pets**: take off, equip, equip best, level up, and release (it asks twice).
- [ ] **Upgrades**: Coin Power raises coin value. Walk Speed makes you faster.
- [ ] Walk up to an egg stand or the green arrow and use the prompt.
- [ ] Jump off the island. You are put back on the plaza.
- [ ] Reset your character. Your pets and walking speed come back.
- [ ] **Daily** has a red dot. Collect it; it can't be collected twice.
- [ ] **Quests** shows three quests, and their bars move as you play.
- [ ] **Islands**: with enough coins, unlock Coral Lagoon and travel there. Its coins are worth 4 times as much.
- [ ] Starfall Summit is dark, and Meadow Island is bright again when you go back.
- [ ] **Rebirth** asks twice, resets coins and Coin Power, and keeps your pets.
- [ ] The two boards on Meadow Island show names and scores (up to 2 minutes after you start; saving must be on).
- [ ] **Saving:** earn coins, press Stop, wait 5 seconds, press Play. Everything is still there.

**Phones and tablets:** open **Test > Device** (the Device Emulator), pick a phone, and try it both ways up.

**Several players:** in the **Test** tab, choose a local server with 2 players and press Start. Check that you see each other's pets, and that one player's coins don't change the other's.

**Want coins for testing?** Set `StartingCoins` in `GameConfig`, and set it back to 0 afterwards. Only new players get it, so if you already have a save, also change `PetEmpire_Studio_v1` in `DataService` to a new name, such as `PetEmpire_Studio_v2`, for a fresh start in Studio. Never change `PetEmpire_Players_v1`: every real player would lose their progress.

## Change the game

Everything you are likely to change is in `ReplicatedStorage > PetEmpire > Config`:

| Script | What it controls |
| --- | --- |
| `GameConfig` | Starting coins, coin value, gem chance, walking speed, how many coins appear, rebirth cost and bonus, friend bonus |
| `PetConfig` | Each pet's name, rarity, power and look |
| `EggConfig` | Egg prices, odds and islands. Each egg's odds must add up to 100, or the server stops with a clear error |
| `UpgradeConfig` | Upgrade prices, levels and strength |
| `RarityConfig` | Rarity colours |
| `IslandConfig` | Island prices and how much their coins are worth |
| `DailyConfig` | The seven login rewards, and the quests |
| `EventConfig` | The weekend event, and one-off events with dates |

Never rename the ids (such as `Fernfox` or `Coral`) after people have played. Saves refer to them. Changing a `Name` is safe.

The islands are in `Workspace > Map`, as `Meadow`, `Coral` and `Starfall`. Edit them like any other model. New ground needs the attribute `CoinGround` set to true before coins appear on it. Keep the parts called `CoinArea`, `Arrival` and `Spawn`. Delete an island and press Play to see the original again.

## Add your own 3D models and art

None are needed: everything is built from Roblox Parts.

- **Pets:** put a Model in `ReplicatedStorage > PetEmpire > CustomPets`. Name it after the pet's id (for example `Fernfox`), set its PrimaryPart, make it face the PrimaryPart's front, and place its feet about 1.45 studs below the PrimaryPart's centre. It replaces the built-in pet everywhere.
- **Eggs, coins, gems and button icons:** `PropBuilder` builds these.
- **Scenery:** edit `Workspace > Map` directly.

Only use models you made or have permission to use.

## Every script and where it lives

| Location | Name | Type | Job |
| --- | --- | --- | --- |
| ServerScriptService > PetEmpireServer | `GameServer` | Script | Starts the server |
| ... > Services | `RemoteService` | ModuleScript | Creates remotes, limits how often they can be used |
| | `DataService` | ModuleScript | Loads and saves player data; the only place money changes |
| | `PlayerService` | ModuleScript | Walking speed, player list, rescuing |
| | `PickupService` | ModuleScript | Coins and gems |
| | `EggService` | ModuleScript | Selling and hatching eggs |
| | `PetService` | ModuleScript | Equip, level up, release |
| | `UpgradeService`, `SettingsService` | ModuleScript | Upgrades, settings |
| | `IslandService` | ModuleScript | Unlocking and travelling |
| | `RebirthService` | ModuleScript | Rebirths |
| | `DailyService` | ModuleScript | Login rewards and quests |
| | `BonusService` | ModuleScript | Friend and event bonuses |
| | `LeaderboardService` | ModuleScript | The two boards |
| | `MapService`, `MapBuilder`, `MapScenery` | ModuleScript | Finds or builds the islands |
| ReplicatedStorage > PetEmpire > Config | (see above) | ModuleScript | Settings |
| ReplicatedStorage > PetEmpire > Shared | `Formulas`, `EggRoller`, `NumberFormat` | ModuleScript | Maths and text |
| | `PartKit`, `PetModelBuilder`, `PropBuilder` | ModuleScript | 3D models |
| | `ClientNet`, `ClientState` | ModuleScript | The player's link to the server |
| StarterPlayer > StarterPlayerScripts > PetEmpireClient | `WorldClient` | LocalScript | Starts the 3D visuals |
| | `PetFollower`, `PickupVisuals`, `DisplayProps`, `IslandMood` | ModuleScript | Following pets, coins, big eggs, time of day |
| StarterGui > PetEmpireUI (ScreenGui) | `UIClient` | LocalScript | Starts the interface |
| | `Kit`, `Windows`, `Hud`, `HatchScreen`, `LoadingScreen` | ModuleScript | Interface pieces |
| ... > Panels | `PetsPanel`, `EggsPanel`, `UpgradesPanel`, `IslandsPanel`, `QuestsPanel`, `DailyPanel`, `RebirthPanel`, `SettingsPanel` | ModuleScript | The eight windows |

The interface is built by these scripts, so there is nothing to draw by hand.

## Remotes

`RemoteService` creates these in `ReplicatedStorage > PetEmpire > Remotes` when the game starts.

| Name | Type | Direction | Use |
| --- | --- | --- | --- |
| `HatchEgg` | RemoteFunction | Player to server | Egg name, and 1 or 3 |
| `PetAction` | RemoteFunction | Player to server | Equip, Unequip, EquipBest, LevelUp, Release |
| `BuyUpgrade` | RemoteFunction | Player to server | Upgrade name |
| `ChangeSetting` | RemoteFunction | Player to server | Setting name, on or off |
| `IslandAction` | RemoteFunction | Player to server | Travel or Unlock, and the island |
| `Rebirth` | RemoteFunction | Player to server | Nothing |
| `ClaimLogin` | RemoteFunction | Player to server | Nothing |
| `ClaimQuest` | RemoteFunction | Player to server | Quest name |
| `ClientReady` | RemoteEvent | Player to server | Asks for the player's own data |
| `StatePatch` | RemoteEvent | Server to player | Sends the player's changed data |
| `PickupCollected` | RemoteEvent | Server to player | Shows the "+6" text |

No remote accepts an amount of money or a pet to give. Players can only ask; the server checks the price, the balance, ownership and space, and picks the pet. Collecting has no remote at all: the server checks where each character is standing.

## How saving protects players

- It saves every minute, when a player leaves, and when a server closes. A server crash can lose about the last minute.
- Only one server can hold a player's save at a time, which prevents copied pets. After a crash, rejoining can take about three minutes.
- If Roblox can't load a save, the player is asked to rejoin. They are never given an empty game that would overwrite their progress.
- If you remove a pet from `PetConfig`, players' copies are set aside in their save instead of deleted.

Days for quests and daily rewards change at midnight UTC.

## For developers

`src` holds the same scripts as plain files for [Rojo](https://rojo.space). `./build.sh` rebuilds the place and runs the checks; it needs `rojo`, `lune` and `selene`. It rebuilds `PetEmpire.rbxlx` from `src`, so **it overwrites changes made in Studio**. `tests/pacing.luau` estimates how long progress takes after a balance change.
