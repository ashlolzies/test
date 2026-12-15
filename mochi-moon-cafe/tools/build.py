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


# ------------------------------------------------------------------
# A ready-to-open place file: MochiMoonCafe.rbxlx
# (Studio: File > Open from File... and pick it. Both scripts are already inside.)
# ------------------------------------------------------------------
def cdata(code):
    return "<![CDATA[" + code.replace("]]>", "]]]]><![CDATA[>") + "]]>"


ref_counter = [0]


def ref():
    ref_counter[0] += 1
    return f"RBX{ref_counter[0]:08X}"


def script_item(cls, name, code):
    return (
        f'<Item class="{cls}" referent="{ref()}"><Properties>'
        f'<string name="Name">{name}</string>'
        f'<bool name="Disabled">false</bool>'
        f'<ProtectedString name="Source">{cdata(code)}</ProtectedString>'
        "</Properties></Item>"
    )


place = f"""<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
<Item class="Workspace" referent="{ref()}"><Properties><string name="Name">Workspace</string></Properties></Item>
<Item class="Lighting" referent="{ref()}"><Properties>
<string name="Name">Lighting</string>
<token name="Technology">4</token>
<float name="ClockTime">18.2</float>
<float name="Brightness">1.8</float>
<bool name="GlobalShadows">true</bool>
</Properties></Item>
<Item class="ServerScriptService" referent="{ref()}"><Properties><string name="Name">ServerScriptService</string></Properties>
{script_item("Script", "GameServer", server)}
</Item>
<Item class="StarterPlayer" referent="{ref()}"><Properties><string name="Name">StarterPlayer</string><token name="CameraMode">1</token><float name="CameraMaxZoomDistance">0.5</float></Properties>
<Item class="StarterPlayerScripts" referent="{ref()}"><Properties><string name="Name">StarterPlayerScripts</string></Properties>
{script_item("LocalScript", "ClientUI", client)}
</Item>
</Item>
</roblox>
"""
(root / "MochiMoonCafe.rbxlx").write_text(place)
print(f"built MochiMoonCafe.rbxlx: {len(place) // 1024} KB")
