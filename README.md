# Turkish Tycoon

Start with one tray of baklava. End with a golden one. Status: **not yet playtested in Roblox** (DONE-UNVERIFIED).

## Play it
1. In Roblox Studio: **File → Open from File** → `build/TurkishTycoon.rbxlx`.
2. To test saving, publish the place to Roblox (your choice; keep it private), then in **Game Settings → Security**
   turn on **Enable Studio Access to API Services**. Without this the game still runs but does not save.
3. Press **Play**.

Stand on the gold pad to buy. Sales pile up in the till: walk to the gold register at the right end of the
belt and use **Haggle & Collect**. Move cats and argue with the ice cream man using the on-screen prompt.

## Work on it
- `rojo serve` syncs `src/` into Studio. `rojo build -o build/TurkishTycoon.rbxlx` rebuilds the place.
- Checks: `lune run tests/run`, `lune run tests/smoke`, `selene src`, `stylua --check src tests`.
- Blender props: see `art/README.md`.
