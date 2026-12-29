# Development playtests after v0.5

Tested through `9eb91a7` in isolated Studio play sessions. The executable changes are in `src/`. The saved v1.rbxl and the open Studio Edit place still contain the original game. Sync the client and server together in a separate test place before release. KeepFind now sends the selected offer and, for swaps, the expected outgoing piece.

## Results

| Area | Observed result |
| --- | --- |
| Saves | Mock store rejected a late save after release. Overlapping saves, rejoin, stale ownership, duplicate close, simulated outage recovery and admin money isolation passed. |
| Purchases | A failed save returned pending. Replaying the oldest starter receipt after 55 newer receipts did not repeat its reward. Invalid and unknown receipts remained pending. |
| Travel | Synthetic tests covered delayed samples, speed boosts, invalid positions, recovery, falls and prolonged idle time. A level-one bike drive with a bowling ball reached Results and the test balance reached $466. |
| Cargo | Held and anchored objects were excluded. A loose item counted. Items left behind were ineligible after departure. A new round cleared that restriction. |
| Showroom | A swap priced at $80 with a $50 trade-in reduced the test balance from $200 to $170. Closing and reopening restored six ordinary Sell buttons. Stale or unaffordable swaps made no change. |
| Levels | All 13 levels reached Packing with 24 items and the appropriate starter vehicle. A Moon Base drive applied ballast and retained travel pay after a bridge crash. A raft drive lost its pearl and was restarted. |
| Passengers | A Studio player who finished aboard a bot's bike received helper pay. Synthetic eligibility checks excluded the owner, late arrivals, departed riders and unapproved riders. |
| Mobile | Checked the HUD in simulated iPhone 7 and 13 portrait and landscape views. The portrait progress strip now fits below the platform controls. Captures showed the UI against a dark background, so contrast over rendered scenery still needs a device check. |

Five bot drives ran together with a Studio player in the sixth lane. All finished. A three-second server sample averaged 60 Heartbeats per second with a longest interval of 21.1 ms. Bots used the repository's test adaptations, including server-controlled rigs.

| Vehicle | Level | Delivered / packed |
| --- | ---: | ---: |
| Bike | 1 | 2 / 3 |
| Van | 3 | 11 / 15 |
| Truck | 4 | 11 / 16 |
| Raft | 6 | 2 / 2 |
| Buggy | 10 | 2 / 2 |

The median of five sets of 2,000 cargo risk checks on level one with eight ordinary packed items fell from 24.316 ms on the original script to 5.156 ms in development. This isolated timing excludes rendering, networking and total frame time.

## Rules to verify before release

- Passenger eligibility requires permission at departure and a seat at both departure and finish.
- The final save clears a streak when the most recent valid driving sample showed missing cargo. Disconnecting with everything aboard preserves it. A brief bounce at disconnect can still count as a loss.
- Implausible movement pauses reward processing. Two seconds of continuously rejected samples return the player to the depot. This can affect extreme lag. It does not detect every form of physics manipulation.
- The starter product retains its recorded receipt IDs. Old IDs already removed by v0.5 cannot be recovered. Revisit profile size before adding frequently bought products.
- The progression simulator estimates about 13.9 hours to reach Galaxy's Edge and 14.5 hours to max upgrades at its default modeled skill. Prices were unchanged.

## Repeatable checks

Use the scripts in [tools/studio](../tools/studio/) with the development sources. Run save-release, save-session, receipts, travel and showroom in Edit mode. The outage test deliberately logs four simulated failures. Run cargo-eligibility on an isolated play server with a spawned player and saving disabled. No real purchases are needed.

Still unverified are real cross-server datastore contention, live Robux settlement, sustained network delay, physical mobile devices and a session with multiple independent clients. No production publish or main-branch merge took place.
