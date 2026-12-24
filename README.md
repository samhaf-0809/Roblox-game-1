# Pack the Van

Cram stuff into whatever you can afford to drive, take it down a bumpy road, get
paid for whatever survives.

Eight levels, each with its own cargo: five on the road, then three at sea. Save
up cash to open the next one, buy a better vehicle (a bike up to a truck, a raft up
to a cargo ship) or upgrade the one you have. Every run has a special order, and
sometimes a giant, golden or rainbow find. Cash builds up as you drive and is kept
even after a crash. Runs with nothing lost build a streak that pays extra, and
there is a 7-day daily reward.

Everyone in a server shares one vehicle and one level for now.

- `src/shared` goes in ReplicatedStorage as `Shared`
- `src/server` goes in ServerScriptService as `Server`
- `src/client` goes in StarterPlayerScripts as `Client`

Where to change things, all in `src/shared`:

- `Config.luau`: rare finds, pay along the way, streak bonus, how fragile glass and
  bombs are, daily rewards, sounds
- `Vehicles.luau`: every vehicle's price, speed, space and springs
- `VehicleBody.luau`: what each vehicle looks like
- `Levels.luau`: roads and seas, cargo, prices and star targets
- `CargoCatalog.luau`: every item, its value and its shape
- `Upgrades.luau`: what the garage sells

Progress only saves in a published place. In an unpublished copy the game runs
normally but forgets everything when you stop.

`art/vehicles` has the Blender designs the road vehicles are based on.
