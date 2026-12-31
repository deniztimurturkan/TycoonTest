# Design
**Loop:** droppers make things → belt carries them → counter fills the till → you haggle to collect → buy the next upgrade.

**Controls:** walk and use prompts (PC and mobile defaults).

**Upgrades:** names, costs and rates are in `src/shared/Config.luau` (the single source of truth). Bought in order.
A simulated full run is about 10.5 minutes, not counting walking.

**Jokes:** auntie's forced tea (speed boost every 45 s), street cat blocks the belt until moved (tip on moving),
dondurma man fakes you out 3 times, then 600 lira (60 s rest), hair transplant clinic, haggling (x1.0–1.5,
never a loss), fluffy wolf mascot who howls on each purchase.

**Left out on purpose:** the wolf hand salute, politics, real people, Robux purchases, sound (no licensed audio yet),
second player (add a plot origin in Config and raise server size; buy pads are already per player).
