# Project bible
| Path | Runs on | Does |
|---|---|---|
| `src/shared` | both | Config, plain rules (Economy, Belt, SaveData). No engine types. |
| `src/server` | server | Main (join/leave/save), Tycoon (all game state), World (builds parts), DataService |
| `src/client` | client | HUD and toasts only |
| `tests` | Lune | unit tests, Roblox stand-in, smoke test |
| `art` | Blender/bpy | prop generator |

**Network:** one RemoteEvent, `Toast` (server → client, a string). The client sends nothing; input is ProximityPrompts
and touch pads handled on the server.

**Rules:** server owns money and saves. Never save over a failed load. Tuning lives in Config. Never commit secrets.
Never publish without being asked. Work stays DONE-UNVERIFIED until the owner has played it.

**Checks:** `lune run tests/run && lune run tests/smoke && selene src && stylua --check src tests && rojo build -o build/TurkishTycoon.rbxlx`
