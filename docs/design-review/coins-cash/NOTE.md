# Coins vs Cash (D12, 2026-12-14)

The user asked for a clearer split between the gold Coins earned in a run and Cash.

## What was wrong
- Rolls became free (D3a), so Coins lost their main use.
- The solo UPGRADES button had been removed from the roll bar, so in solo Coins could not be spent at all. They just piled up.
- Both currencies came from kills (Cash = CoinReward x 0.4), so they felt like the same number twice.
- The Coin chip tooltip still said "Spend them on rolls". A loading tip still said "one turret of each type".

## The rule now
**Does it last after the run? Pay with Cash. Only this run? Pay with Coins.**

| | Coins (gold) | Cash (green $) |
|---|---|---|
| Lasts | this run only (solo checkpoints keep them) | forever (only Rebirth resets it) |
| Earned from | every kill, wave clears, selling items | every kill, scaled by the monster (bigger monsters, later waves and harder worlds pay more); a **boss bounty** (x3); a **world clear bonus** (+50% of the run's kill Cash); daily rewards, Lucky Spin |
| Spent on | the **RUN SHOP**: turret damage / fire rate / range, max health, Field Repair, Extra Turret / Extra Wall slots, run Luck, Coin Magnet | **Dice** (Luck) and the **Upgrade tree** (permanent Luck, Roll Speed, Cash, Start Coins, Storage, Damage, Health...) |
| Opened from | gold Run Shop tile (only in a run, it takes the Rebirth tile's place), tapping the Coin chip, co-op BASE SHOP | Dice and Upgrade tiles |

Start Coins in the upgrade tree is the bridge: Cash makes every future run start richer.

## Review rounds
1. `r1_runshop_nothing_affordable.jpg`: you start with 300 Coins, but the cheapest upgrade cost 400, so everything was grey. First prices were lowered to 200-350 (Vitality / Long Barrels 250, Coin Magnet 200). Now one upgrade can be bought at once.
2. `r1_runshop_missing_arrow_glyph.jpg`: the "➜" between now and next drew as an empty box (missing from the font). It now reads "next +30%" in green.
3. `r1_phone_title_cut.jpg`: on iPhone 17 Pro the Coins pill covered "RUN SHOP". The pill now scales with the window (24%, 92-150 px).
4. Finals: `final_runshop_desktop.jpg`, `final_runshop_phone.jpg`, and `final_run_hud_badge.jpg`, where the Run Shop tile gets a red badge once something is affordable.

## Measured in a playtest (Grasslands, 3 Common turrets)
- Wave 1 paid about 96 Coins + 38 Cash.
- The wave-10 boss paid a **+$313 Cash** bounty with its own toast.
- Every Run Shop item was bought once and checked:
  - Extra Turret raised the cap 3 to 4, and Extra Wall did the same for walls.
  - Vitality took max health 100 to 120.
  - Fortune Boost took Luck 1 to 1.1.
  - Field Repair refuses ("Nothing needs repairs") without charging.
