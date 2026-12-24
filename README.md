# Pack the Van

Cram stuff into a van, drive a bumpy road, get paid for whatever survives.

Five levels, each with its own cargo and road. Get 2 stars on a level to open
the next. Cash buys van upgrades. There is a 7-day daily reward streak.

- `src/shared` goes in ReplicatedStorage as `Shared`
- `src/server` goes in ServerScriptService as `Server`
- `src/client` goes in StarterPlayerScripts as `Client`

Where to change things, all in `src/shared`:

- `Config.luau`: how fragile glass and bombs are, daily rewards, sounds
- `Levels.luau`: roads, cargo and star targets
- `CargoCatalog.luau`: every item, its value and its shape
- `Upgrades.luau`: what the garage sells

Progress only saves in a published place. In an unpublished copy the game runs
normally but forgets everything when you stop.
