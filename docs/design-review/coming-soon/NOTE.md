# Worlds 6-8 COMING SOON (2026-12-16)

User ask: "in terms of the other worlds, puase on them, label them as coming soon". List: `Data.Lobby.ComingSoon`
(OceanIslands, HauntedForest, SkyRealm).

- PLAY menu (`play-menu-desktop.jpg`, `play-menu-phone.jpg`): a gold "COMING SOON" tag, tilted -6 deg and swaying,
  over the card art; "New world on the way" in gold; the card is dimmed like a locked one, no padlock. A tap plays the
  error sound and keeps the current pick. The default pick skips them.
- Lobby portals (`portal-desktop.jpg`): they stay sealed (chains and padlock) and the dark pill reads "NEW WORLD /
  COMING SOON" in gold (the locked ones read "LOCKED / Clear World N"). The walk-up card (`portal-card-desktop.jpg`)
  says "COMING SOON: a new world on the way" and its button is a grey "COMING SOON" with a padlock, no PLAY.
- Server (`PartyService`): solo, party world picks, the Studio shortcut and party starts refuse them. Tested: a
  `PartyRequest("Solo", {World = "OceanIslands"})` from the client got "Ocean Islands is coming soon" and the game
  stayed in the lobby.
- Critique: the tag reads first on the card, as it should. Considered dimming the cards more; they already use the
  locked tint, so no change.
