"""Builds the two copy-paste files in paste-into-studio/ from src/.

Run from the mochi-moon-cafe folder:  python3 tools/build.py

A line like
    local Build = require(script.Parent:WaitForChild("Build")) --@inline server/Build.lua
gets replaced with the module's code, so everything fits in ONE script.
If a module was already inlined earlier, it just reuses it.
"""
import re
from pathlib import Path

root = Path(__file__).resolve().parent.parent
src = root / "src"
out = root / "paste-into-studio"
out.mkdir(exist_ok=True)

MARKER = re.compile(r"^([ \t]*)local (\w+) = require\(.*\)[ \t]*--@inline (\S+)[ \t]*$", re.M)


def indent(text, prefix):
    return "\n".join((prefix + line) if line.strip() else "" for line in text.splitlines())


def expand(text, defined):
    def replace(match):
        pad, name, path = match.groups()
        if name in defined:
            return f"{pad}local {name} = {name} -- (already loaded above)"
        defined.add(name)
        body = expand((src / path).read_text().rstrip(), defined)
        return f"{pad}local {name} = (function()\n{indent(body, pad + chr(9))}\n{pad}end)()"

    return MARKER.sub(replace, text)


def header(kind, where, name):
    return (
        "-- ============================================================\n"
        f"-- MOCHI MOON CAFE - {name}\n"
        f"-- Make a *{kind}* inside {where} and paste ALL of this in.\n"
        "-- (Generated from src/ by tools/build.py - edit the src files, not this one.)\n"
        "-- ============================================================\n\n"
    )


server = expand((src / "server/GameServer.server.lua").read_text(), set())
assert "require(" not in server, "a require() was left in the server script"
(out / "1-GameServer.lua").write_text(header("Script", "ServerScriptService", "GameServer (ALL-IN-ONE)") + server)

client = expand((src / "client/ClientUI.client.lua").read_text(), set())
(out / "2-ClientUI.lua").write_text(header("LocalScript", "StarterPlayer > StarterPlayerScripts", "ClientUI") + client)

for f in sorted(out.iterdir()):
    print(f"built {f.name}: {len(f.read_text().splitlines())} lines")
