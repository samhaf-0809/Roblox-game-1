# Studio helpers

Scratch scripts that drive the open Pack the Van place through Roblox Studio's own link
(`%LOCALAPPDATA%\Roblox\mcp.bat`). Rough, but they work. They write pictures and json next to
themselves, so copy this folder to a scratch folder and run them there, in Git Bash, with
`export PYTHONIOENCODING=utf8 PYTHONUTF8=1`.

- `window.ps1`: is Studio minimised (3D pictures come out black), and how long the PC has been idle.
- `push.py [x flags]` then `py mcp.py c_push.json`: puts `src/` in the open place (Edit mode). With no
  flags it is the real game. Flags make a test copy: `own` (everything unlocked), `rich`, `bots`,
  `fakestore`, `fakeids`, `receipt`. `PTV_SRC` points it at another copy of `src`.
- `bash p.sh x own bots`: installs a test copy and presses Play.
- `same.py`: checks that what is in Studio is exactly what is in `src/`. Run it before saving.
- `lib.py`: `S(code)` runs Luau on the server, `C(code)` on the client, `snap(name)` takes a picture,
  `click(text)` presses a button, `con()` shows the console. `sz.py` adds `play(on)`, `dev(device)`,
  `reset()` and `E(code)` for Edit mode; `th.py` adds `ask("level:3")`, an admin command.
- `race.py van,1,full ...`: stand-in players drive loaded vehicles. Results are noisy.
- `k9.py`, `k10.py`: the packing pictures for the thumbnail. `v2.py`, `v4.py` to `v6.py`: vehicles and shop.
