# Pack the Van

Cram stuff into whatever you can afford to drive, take it down a bumpy road, get
paid for whatever survives.

Thirteen levels, each with its own cargo: five on the road, four at sea, then four in
space. Save up cash to open the next one, buy a better vehicle (a bike up to a monster
truck, a raft up to a hovercraft, a buggy up to a star freighter) or upgrade the one you
have. Barriers shut half the road, bridges zigzag, and hay bales, sharks or asteroids
cross from side to side: being hit costs speed and gives the load a jolt. Every run has a special order. Cash
builds up as you drive and is kept even after a crash, and the further you get the
more it pays. Runs with nothing lost build a streak that pays extra, and there is a
7-day daily reward that grows with your furthest level. Three hourly, three daily and three
weekly jobs pay extra: somebody stands by your depot to hand them out, with a "!" overhead
when there is cash to collect.

Driving fast multiplies what the cargo pays. It starts at x1, climbs with your speed on every
stretch of road and drops while you crawl. Each vehicle is judged against its own top speed, the
bike, saloon and pickup only get part of the bonus (`bonus` in `Vehicles.luau`),
and later levels expect a better engine. The last upgrade levels are priced for the late game.

Prices are set so each unlock takes a typical player a little longer than the one before,
from about a minute for the first to about two hours for the last. A new level or vehicle
needs its price, and the ones after it, set with that in mind. `py tools/progression.py` estimates the times.

24 things wait at the depot, so what fits aboard is the limit. Every 20 seconds they are
swapped for new ones, except whatever is loaded, being carried or set down nearby. About
1 swap in 4 has a rare find: golden, giant or rainbow, and very rarely two or three at
once, which multiplies the price. Two garage upgrades make swaps quicker (down to 12
seconds) and rare finds likelier (up to 2.5 times). So does the collection book, by 1% for every 5 entries, and
the lucky event. The counter on the right of the screen shows all of it multiplied together, and pointing at it (or tapping it) shows each part.

A timed event starts every eight minutes and lasts three: low gravity (1.5x cash), lucky
finds (3x more rare finds) or cash rush (2x cash).

About one drive in four has a power-up on the road, marked by a tall beam: 1.5x cash or
1.5x speed until the end of that run.

A rare find you deliver can be kept instead of sold. It goes in the showroom beside your
road and earns cash, and half as much while you are away, for up to eight hours.

Up to six players share a server, each with their own lane, vehicle and level. Anyone
can walk along the street to another lane, and friends can load each other's vehicles,
ride along and get paid the same, up to two three-star runs of their own furthest level.
Set the place's max players to 6.

With anybody else on the server, each level also has one big delivery waiting beside the vehicle
(`big` in `Levels.luau`), worth the level's first star. Two people must hold it at once to lift it.
The second can be a stranger, who may then ride along for the pay but can't touch anything else.
Admin > New cargo > "Big, lift alone" lets one person try it.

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
- `Props.luau`: the pieces scenery is made of, for the server and each player's own screen
- `EventKinds.luau`: the timed events
- `Powerups.luau`: the power-ups on the road
- `Themes.luau`: the colours and scenery of each kind of level
- `shared/Layout.luau`: where the lanes, sidewalks and shared road stand (three lanes a side, the far side is the near side turned round)
- `Luck.luau`: what makes rare finds likelier
- `Pace.luau`: how much driving fast pays
- `Dressing.luau`: the snow, sand, straw, cracks and puddles lying on the roads
- `client/Weather.luau`: falling snow and rain, blowing sand and embers
- `client/Rollers.luau`: moves the things that cross the road, and how hard they hit
- `Gravity.luau`: how strongly things fall. The space levels have less, but packed cargo keeps its usual weight
- `client/Space.luau`: the black hole, planets, stars, comets and shooting stars
- `Balance.luau`: keeps vehicles level, and helps them off a ledge they are stuck on
- `client/Glow.luau`: the few real lights that move between whatever glows near the player
- `client/Offline.luau`: the banner about offline earnings over the Esc menu
- `shared/Jobs.luau`: the hourly, daily and weekly jobs, what they pay and when they change; `client/Jobs.luau` is their menu
- `client/Carry.luau`: carrying cargo on the player's own computer, so it keeps up with the cursor
- `client/Phone.luau`: moves the buttons and text to the sides on phones and tablets
- `client/Backdrop.luau`: the sky, light, walls and tunnels, drawn on each player's own screen
- `Levels.luau`: roads and seas, cargo, prices and star targets. Saves keep levels by number, so putting one in the middle needs `moved` there and `relayout` in `server/Systems/Data.luau` brought up to date
- `CargoCatalog.luau`: every item, its value and its shape
- `Upgrades.luau`: what the garage sells
- `shared/Shop.luau`: what the Robux shop sells, with the ids from the Creator Dashboard (0 until there is one; while all are 0 only the owner sees the shop). `server/Systems/Shop.luau` hands over what was bought, `server/Systems/Passes.luau` asks Roblox who has which pass (never saved), `client/Shop.luau` is the menu

The account that owns the game gets an Admin button with controls for testing: cash, levels,
vehicles, upgrades, rare cargo, events and power-ups. The first one used freezes the real
save, which comes back on leaving or with "Put my real save back". The server checks who asks.
"My passes" plays without the Robux passes the owner really has, until pressed again or they
leave, and the buttons beside it switch one pass at a time. Neither freezes the save or
touches what they own. "Give starter pack" does freeze it.

Progress only saves in a published place. In an unpublished copy the game runs
normally but forgets everything when you stop.

`src/server/Systems/Steps.luau` counts how far new players get, from joining to buying level 2.
The live game's numbers are on the Creator Dashboard under Analytics > Funnels.

`art/vehicles` has the Blender designs the road vehicles are based on.
`art/lavalab/build.py` makes the Lava Lab models (run in Blender, output in `out`, not kept here). They are uploaded (`ids.json`) and live in the place itself as `ReplicatedStorage.Scenery`, because scripts cannot set their textures. `ripples.py` draws the puddle ripples, uploaded as `ripples` in `ids.json`.
