# Mochi Moon Café

A cute café life sim... that is not what it seems.

You get a job at Mochi Moon Café in a little Japanese town. Theo, the owner, is
sweet and generous. A hooded stranger keeps coming in and staring at you. Over five
days the cosy shifts get darker. Who is actually watching you?

## Easiest way to play (open the place file)

1. Download **`MochiMoonCafe.rbxlx`**.
2. Open **Roblox Studio**. Click **File > Open from File...** and pick `MochiMoonCafe.rbxlx`.
3. Press **Play**. You should see the title screen with the bunny and the moon.

Everything is already inside: the server script, the screen script, and Future lighting.

To publish: **File > Publish to Roblox**. Then, on the Creator Hub, open your game's
settings and turn on **Studio Access to API Services** so saving works.

## Other way: paste the scripts yourself

If you'd rather use your own place:

| File | Make a... | Put it in |
| --- | --- | --- |
| `paste-into-studio/1-GameServer.lua` | **Script** | ServerScriptService |
| `paste-into-studio/2-ClientUI.lua` | **LocalScript** | StarterPlayer > StarterPlayerScripts |

Also set **Lighting > Technology** to **Future**.

## What's in the game

- **Title screen**: a dusky pink sky over the lobby, a sleepy moon, and a bunny barista
  holding out a cup of tea. Tap the bunny a few times. Wait around long enough and you
  might see something you shouldn't.
- **Play Alone**: the full story. Progress saves, so you can Continue later.
- **With Friends**: you go to **Sakura Street**, the lobby:
  - Walk into one of the little cafés (Table for Two, Three, Four or Five) at the end of the street.
  - A 30-second countdown starts. It restarts when someone new joins, and drops to 5 seconds when the table is full.
  - Everyone at the table is sent to their own café together. Story choices are decided by a vote.
- **Things to do in the lobby**:
  - Collect glowing **petals**. They come back after a minute.
  - Buy items at **Sakura Goods**: Paper Flashlight, Lucky Omamori (+30 seconds to escape), Bunny Ears, Petal Trail.
  - Get free snacks at the food stalls.
  - Draw a fortune and ring the bell at the shrine.
  - Feed the koi at the pond.
  - Read the notice board (look closely at the newest poster).
- **The story**: five days in the café, then Day Six. There are four endings to find.

## Things you can change

- **Music**: at the top of `2-ClientUI.lua` (or the ClientUI script inside the place),
  paste Roblox audio IDs into the `MUSIC` list.
- **Gamepasses**: create them on the Creator Hub (your game > Monetization > Passes).
  Then paste each pass ID into `StoryData.GamePasses` (near the bottom of `src/server/StoryData.lua`).
  While an ID is 0, that pass shows as "coming soon".
- **Story text, menu, prices, shop items**: all in `src/server/StoryData.lua`.

After editing anything in `src/`, run `python3 tools/build.py` to rebuild the paste
files and the `.rbxlx`.

## Testing with friends in Studio

Go to **Test > Clients and Servers** and pick 2 players. Then press **Start**.

## Files

```
src/server/GameServer.server.lua   game flow, lobby, shop, sessions, dialogue
src/server/StoryData.lua           all story text, menu, endings, shop items
src/server/CafeWorld.lua           builds the café, the street outside and the bedroom
src/server/Lobby.lua               builds Sakura Street
src/server/Build.lua               building helpers (trees, lanterns, signs...)
src/client/ClientUI.client.lua     everything on screen
tools/build.py                     makes paste-into-studio/ and MochiMoonCafe.rbxlx
```
