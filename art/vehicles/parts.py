"""Turns out/game_meta.json into src/shared/VehicleParts.luau. Run it after build.py."""
import json
import pathlib

here = pathlib.Path(__file__).resolve().parent
meta = json.loads((here / "out" / "game_meta.json").read_text())


def n(*values):
    return ", ".join(f"{round(v, 3):g}" for v in values)


# Bumper to bumper, and floor to wall top, as drawn. Vehicles.luau may ask for more.
DRAWN = {"bicycle": (18.85, 1.9), "saloon": (20.9, 1.3), "pickup": (20.9, 1.65), "van": (22.8, 5.8), "truck": (32.7, 5.2)}

lines = [
    "--!strict",
    "-- Made by art/vehicles/parts.py from the Blender files. Don't edit it by hand.",
    "-- Heights are above the ground and Z is measured back from the front bumper.",
    "",
    "-- mesh, zone, material, size, position",
    "export type Part = { mesh: string, zone: string, mat: string, size: Vector3, at: Vector3 }",
    "export type Wheel = { at: Vector3, parts: { Part } }",
    "-- `length` and `walls` are its size as drawn. When a vehicle is bigger, the bed",
    "-- stretches between `from` and `to`, and the walls between `low` and `high`.",
    "export type Design = { length: number, walls: number, from: number, to: number, low: number, high: number, parts: { Part }, wheels: { Wheel } }",
    "",
    "local v = Vector3.new",
    "local function p(mesh: string, zone: string, mat: string, size: Vector3, at: Vector3): Part",
    "\treturn { mesh = mesh, zone = zone, mat = mat, size = size, at = at }",
    "end",
    "",
    "return {",
]


def part(piece, front, indent):
    x, y, z = piece["at"]
    return f'{indent}p("{piece["mesh"]}", "{piece.get("zone", "")}", "{piece["mat"]}", v({n(*piece["size"])}), v({n(x, y, z + front)})),'


for name, design in meta.items():
    front, cut = design["front"], design["slice"]
    lines.append(f"\t{name} = {{")
    length, walls = DRAWN[name]
    lines.append(f'\t\tlength = {n(length)}, walls = {n(walls)},')
    lines.append(f'\t\tfrom = {n(front - cut["y1"])}, to = {n(front - cut["y2"])}, low = {n(cut["z1"])}, high = {n(cut["z2"])},')
    lines.append("\t\tparts = {")
    lines += [part(piece, front, "\t\t\t") for piece in design["parts"]]
    lines.append("\t\t},")
    lines.append("\t\twheels = {")
    for wheel in design["wheels"].values():
        x, y, z = wheel["at"]
        lines.append(f"\t\t\t{{ at = v({n(x, y, z + front)}), parts = {{")
        lines += [part(piece, 0, "\t\t\t\t") for piece in wheel["parts"]]
        lines.append("\t\t\t} },")
    lines.append("\t\t},")
    lines.append("\t},")
lines.append("} :: { [string]: Design }")
(here.parents[1] / "src" / "shared" / "VehicleParts.luau").write_text("\n".join(lines) + "\n", encoding="utf8", newline="\n")
print(len(lines), "lines")
