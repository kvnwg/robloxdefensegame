# Coins merge (D17), 2026-12-15

User: "upgrades should be coins. not cash. theres not reliable source of cash", then "i dont even understand what coins and cash are used for that are different", and picked "Dice move to Coins too".

There is now one currency, **Coins**. They are kept in the profile forever and spent on Dice, the Upgrade tree and the Run Shop. Cash is gone (old saves move their Cash into Coins once).

## What changed on screen
- **Lobby:** the big green "$ Cash" bottom-left is now a gold coin and a gold number. The line under it shows your real Luck from dice, upgrades, rebirths and the Index (it used to say "Luck x1" whatever you owned), plus "Rebirths N".
- **Run:** the bottom-left block hides; Coins show only in the roll-bar chip, so there is one number on screen at a time.
- **Dice Shop, Upgrade tree, Rebirth, Shop, Spin, Daily, Quests:** coin icons and "Coins" everywhere; no "$".

## Critique rounds
1. `01-round1-lobby-coins.jpg`, `04-round1-upgrade-tree.jpg`:
   - The line under the Coins sat under the coin icon, not the number.
   - It said "Luck x1" although the Stone die (x2) was equipped.
   - The tree's balance was green (a Cash leftover) next to gold coin prices.
2. Fixes:
   - The line now starts at the number.
   - The server sends the lobby Luck (`RunPlayerService:Sync` without a run).
   - The tree balance is gold.
   - `07-round2-rebirth-and-lobby-coins.jpg`: Rebirth shows "1x Coins > 1.5x Coins" and "Resets Coins, dice and upgrades".
   - `05-phone-lobby.jpg`, `06-phone-run.jpg`, `08-phone-shop-2x-coins.jpg`: the phone layouts.
