"""Builds the two copy-paste files in paste-into-studio/ from src/.
Run from the mochi-moon-cafe folder:  python3 tools/build.py
"""
from pathlib import Path

root = Path(__file__).resolve().parent.parent
src = root / "src"
out = root / "paste-into-studio"
out.mkdir(exist_ok=True)

def inline(path):
    body = (src / path).read_text().rstrip()
    indented = "\n".join(("\t" + line) if line.strip() else "" for line in body.splitlines())
    return "(function()\n" + indented + "\nend)()"

server = (src / "ServerScriptService/GameServer.server.lua").read_text()
header = (
    "-- ============================================================\n"
    "-- MOCHI MOON CAFE - GameServer (ALL-IN-ONE)\n"
    "-- Make a *Script* inside ServerScriptService and paste ALL of this in.\n"
    "-- (Generated from src/ by tools/build.py - edit the src files, not this one.)\n"
    "-- ============================================================\n\n"
)
old_story = 'local StoryData = require(ReplicatedStorage:WaitForChild("StoryData"))'
old_world = 'local WorldBuilder = require(script.Parent:WaitForChild("WorldBuilder"))'
assert old_story in server and old_world in server
server = server.replace(old_story, "local StoryData = " + inline("ReplicatedStorage/StoryData.lua"))
server = server.replace(old_world, "local WorldBuilder = " + inline("ServerScriptService/WorldBuilder.lua"))
(out / "1-GameServer.lua").write_text(header + server)

client = (src / "StarterPlayerScripts/ClientUI.client.lua").read_text()
client_header = (
    "-- ============================================================\n"
    "-- MOCHI MOON CAFE - ClientUI\n"
    "-- Make a *LocalScript* inside StarterPlayer > StarterPlayerScripts and paste ALL of this in.\n"
    "-- ============================================================\n\n"
)
(out / "2-ClientUI.lua").write_text(client_header + client)
print("built", *(p.name for p in out.iterdir()))
