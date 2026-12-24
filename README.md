# Pack the Van

Cram stuff into whatever you can afford to drive, take it down a bumpy road, get
paid for whatever survives.

Eight levels, each with its own cargo: five on the road, then three at sea. Save
up cash to open the next one, buy a better vehicle (a bike up to a truck, a raft up
to a cargo ship) or upgrade the one you have. Every run has a special order. Cash
builds up as you drive and is kept even after a crash, and the further you get the
more it pays. Runs with nothing lost build a streak that pays extra, and there is a
7-day daily reward.

24 things wait at the depot, so what fits aboard is the limit. Every 20 seconds they are
swapped for new ones, except whatever is loaded, being carried or set down nearby. About
1 swap in 4 has a rare find: golden, giant or rainbow, and very rarely two or three at
once, which multiplies the price. Two garage upgrades make swaps quicker (down to 12
seconds) and rare finds likelier (up to twice as likely).

A timed event starts every eight minutes and lasts three: low gravity (1.5x cash), lucky
finds (3x more rare finds) or cash rush (2x cash).

A rare find you deliver can be kept instead of sold. It goes in the showroom beside your
road and earns cash, for up to eight hours while you are away.

Up to six players share a server, each with their own lane, vehicle and level. Anyone
can walk along the street to another lane, and friends can load each other's vehicles,
ride along and get paid the same. Set the place's max players to 6.

- `src/shared` goes in ReplicatedStorage as `Shared`
- `src/server` goes in ServerScriptService as `Server`
- `src/client` goes in StarterPlayerScripts as `Client`

Where to change things, all in `src/shared`:

- `Config.luau`: lanes, rare finds, pay along the way, streak bonus, how fragile glass and
  bombs are, daily rewards, sounds
- `Vehicles.luau`: every vehicle's price, speed, space and springs
- `VehicleBody.luau`: what each vehicle looks like
- `VehicleParts.luau`: where the Blender parts go (made by `art/vehicles/parts.py`), and `VehicleMeshes.luau`: their asset ids once uploaded
- `ShowroomRules.luau`: what kept rare finds earn
- `EventKinds.luau`: the timed events
- `Themes.luau`: the colours and scenery of each kind of level
- `Levels.luau`: roads and seas, cargo, prices and star targets
- `CargoCatalog.luau`: every item, its value and its shape
- `Upgrades.luau`: what the garage sells

Progress only saves in a published place. In an unpublished copy the game runs
normally but forgets everything when you stop.

`art/vehicles` has the Blender designs the road vehicles are based on.
