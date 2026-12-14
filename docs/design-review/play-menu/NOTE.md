# Lobby PLAY button and PLAY menu (party pads removed)

User request: remove the party pads; a PLAY button at the bottom middle opens a menu to play solo or with others.

- **PLAY button:** big gold chunky button bottom-centre (lobby only), with a shine sweep every 3.5 s. Turns teal and reads "PARTY 2/4" while you're in a party.
- **Menu** (`PlayMenuController`, in the `PartyUI` ScreenGui): SOLO / WITH OTHERS tabs over one 4x2 world grid. Each tile has a world-coloured strip and number; locked tiles show a lock in place of the number with "Clear world N"; the picked tile has a gold outline.
  - SOLO: FRESH START / CONTINUE · WAVE N, then PLAY SOLO.
  - WITH OTHERS: open parties in this server (leader, world, n/max, JOIN / FULL / LOCKED / STARTING), and CREATE A PARTY (2/3/4 players).
  - In a party: member slots with headshots and a crown for the leader, size picker (leader), INVITE (Roblox invite prompt), LEAVE, START (needs 2+) with a countdown that opens the menu for every member.

## Rounds
1. r1: the pack's "Play" icon is a flaming sword (wrong on the button, the title and PLAY SOLO); the lock icon overlapped the "Clear world" text.
2. r2: icons removed from the buttons, crown title icon, lock replaces the number. Panel too short: the WITH OTHERS section and PLAY SOLO got cut off.
3. Final: panel max height 500; member slots tightened.

Not checked yet: phone layout in the Device emulator (the body scrolls on short screens).
