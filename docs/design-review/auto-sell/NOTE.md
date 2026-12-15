# Full bag: rolls turn into Coins (2026-12-15)

User report: "if the bag is full and a worse item than all the ones in the bag comes up, it doesnt auto sell and get converted into gold, it just deletes".

The server already sold it (`RollService:AutoSellOverflow`), but a Common sells for a few Coins and the only sign was a toast every 10 s. So the item looked like it just vanished.

Now `RevealController` soldFx plays when a roll result carries `AutoSold`:

- **The new roll is sold:** it shows for 0.55 s × reveal speed. Then a gold disc with a light ring swells over the gem while the item shrinks away. "SOLD +N Coins" rises where the name was, and the coins fly from the slot into the Coin chip (`CoinFlyController.FlyFrom`) with the cash-register sound.
- **An older bag item is sold:** the new one stays, and "Sold <name> +N Coins" rises under the tier line.

## Rounds

1. `round1-desktop.jpg`: label at the gem's centre. The coins covered it and it ran into the "1 in N". The flash faded so fast that it barely showed.
2. `round2-desktop.jpg`: label moved down to the item name's spot, so it reads. The flash was still too faint: it faded while the item was still at full size, because Back-In barely moves for most of its time.
3. `final-desktop.jpg`, `final-phone.jpg`: the flash swells and holds its gold for 0.28 s, then fades, so the item visibly turns to gold before it goes. Both sizes read clearly.
