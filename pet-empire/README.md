# Pet Empire: Stage 1

A playable Roblox pet simulator: collect coins, hatch eggs, build a pet team and buy upgrades.

**Stage 1 does not save progress.** Everything resets when a player leaves. Saving is the first job of Stage 2, so don't make the game public yet.

## Open it

1. Install Roblox Studio from https://create.roblox.com and sign in.
2. Unzip this folder.
3. In Studio, choose **File > Open from File** and pick `PetEmpire.rbxlx`.
4. Press **Play** (or F5). Every script is already in place, so there is nothing to paste.
5. Press **Stop** (Shift+F5) before you edit. Changes made while playing are thrown away.

To keep it in your Roblox account, choose **File > Publish to Roblox**. New games start private.

## Test it in Studio

Open **Window > Output** (or **View > Output**) first. You should see `[PetEmpire] Server ready`, and no red text.

- [ ] You arrive on the plaza facing three eggs, with a Sproutling behind you.
- [ ] Walking into a coin adds 6 coins (5 x 1.2 from Sproutling).
- [ ] The goal bar fills up. At 100 coins, open **Eggs** and hatch a Meadow Egg.
- [ ] The odds are visible before you pay.
- [ ] The new pet joins you, and coins are now worth more.
- [ ] **Pets**: take off, equip, equip best, level up, and release (it asks twice).
- [ ] **Upgrades**: Coin Power raises coin value. Walk Speed makes you faster.
- [ ] Walk up to an egg stand or the green arrow and use the prompt.
- [ ] Jump off the island. You are put back on the plaza.
- [ ] Reset your character. Your pets and walking speed come back.

**Phones and tablets:** open **Test > Device** (the Device Emulator), pick a phone, and try it both ways up.

**Several players:** in the **Test** tab, choose a local server with 2 players and press Start. Check that you see each other's pets, and that one player's coins don't change the other's.

**Want coins for testing?** Set `StartingCoins` in `GameConfig`, and set it back to 0 afterwards.

## Change the game

Everything you are likely to change is in `ReplicatedStorage > PetEmpire > Config`:

| Script | What it controls |
| --- | --- |
| `GameConfig` | Starting coins, coin value, gem chance, walking speed, how many coins appear |
| `PetConfig` | Each pet's name, rarity, power and look |
| `EggConfig` | Egg prices and odds. Each egg's odds must add up to 100, or the server stops with a clear error |
| `UpgradeConfig` | Upgrade prices, levels and strength |
| `RarityConfig` | Rarity colours and level-up prices |

The island is in `Workspace > Map`. Edit it like any other model. New ground needs the attribute `CoinGround` set to true before coins appear on it. Keep the parts called `CoinArea` and `Spawn`. Delete `Map` and press Play to see the original again.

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
| | `DataService` | ModuleScript | Holds player data; the only place money changes |
| | `PlayerService` | ModuleScript | Walking speed, player list, rescuing |
| | `PickupService` | ModuleScript | Coins and gems |
| | `EggService` | ModuleScript | Selling and hatching eggs |
| | `PetService` | ModuleScript | Equip, level up, release |
| | `UpgradeService`, `SettingsService` | ModuleScript | Upgrades, settings |
| | `MapService`, `MapBuilder` | ModuleScript | Finds or builds the island |
| ReplicatedStorage > PetEmpire > Config | (see above) | ModuleScript | Settings |
| ReplicatedStorage > PetEmpire > Shared | `Formulas`, `EggRoller`, `NumberFormat` | ModuleScript | Maths and text |
| | `PartKit`, `PetModelBuilder`, `PropBuilder` | ModuleScript | 3D models |
| | `ClientNet`, `ClientState` | ModuleScript | The player's link to the server |
| StarterPlayer > StarterPlayerScripts > PetEmpireClient | `WorldClient` | LocalScript | Starts the 3D visuals |
| | `PetFollower`, `PickupVisuals`, `DisplayProps` | ModuleScript | Following pets, coins, big eggs |
| StarterGui > PetEmpireUI (ScreenGui) | `UIClient` | LocalScript | Starts the interface |
| | `Kit`, `Windows`, `Hud`, `HatchScreen` | ModuleScript | Interface pieces |
| ... > Panels | `PetsPanel`, `EggsPanel`, `UpgradesPanel`, `SettingsPanel` | ModuleScript | The four windows |

The interface is built by these scripts, so there is nothing to draw by hand.

## Remotes

`RemoteService` creates these in `ReplicatedStorage > PetEmpire > Remotes` when the game starts.

| Name | Type | Direction | Use |
| --- | --- | --- | --- |
| `HatchEgg` | RemoteFunction | Player to server | Egg name, and 1 or 3 |
| `PetAction` | RemoteFunction | Player to server | Equip, Unequip, EquipBest, LevelUp, Release |
| `BuyUpgrade` | RemoteFunction | Player to server | Upgrade name |
| `ChangeSetting` | RemoteFunction | Player to server | Setting name, on or off |
| `ClientReady` | RemoteEvent | Player to server | Asks for the player's own data |
| `StatePatch` | RemoteEvent | Server to player | Sends the player's changed data |
| `PickupCollected` | RemoteEvent | Server to player | Shows the "+6" text |

No remote accepts an amount of money or a pet to give. Players can only ask; the server checks the price, the balance, ownership and space, and picks the pet. Collecting has no remote at all: the server checks where each character is standing.

## For developers

`src` holds the same scripts as plain files for [Rojo](https://rojo.space). `./build.sh` rebuilds the place and runs the checks; it needs `rojo`, `lune` and `selene`. It rebuilds `PetEmpire.rbxlx` from `src`, so **it overwrites changes made in Studio**. `tests/pacing.luau` estimates how long progress takes after a balance change.
