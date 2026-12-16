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

- **Title screen**: your logo (a grey placeholder until you add it), a dusky pink sky over
  the lobby, a sleepy moon, and a bunny barista. Tap the bunny a few times.
- **Play Alone**: straight into the café, the full story. Progress saves.
- **With Friends**: you go to **Sakura Street**, the lobby:
  - Walk to one of the little cafés (Table for Two, Three, Four or Five) at the north end, past the big tree.
    Step inside, or sit on a cushion (walk onto it, or press **E**).
  - A 30-second countdown starts. It restarts when someone new joins, and drops to 5 seconds when the table is full.
  - Everyone at the table goes to their own café together. Story choices are decided by a vote.
- **The lobby menu** (left side, only in the lobby): Rewards, Endings, Profile, Settings, Invite Friends.
  On a computer, press **M** to free your mouse to click it (press M again to look around).
- **Things to do in the lobby**:
  - Talk to people: Fumiko at Sakura Goods, Pip by the lantern fund box, Mr. Sato and Grandma Ume at the shrine,
    Hina at the koi pond, Daichi in the Break Room, Kenji doing deliveries.
  - Play **Mochi Catch** on the arcade machines in the Break Room (east path from the big tree). Kick the big ball around.
  - Check the **leaderboards** by the spawn (tap the tabs, or use "Switch board").
  - Buy items at **Sakura Goods**, take free snacks, draw a fortune, ring the shrine bell, feed the koi,
    read the notice board, and pick up glowing petals.
- **Rewards**: daily login (7-day streak), playtime rewards, ending rewards, and 3 free revives for joining your group.
- **The story**: five days in the café, then Day Six. Four endings to find.

## Lighting: turn on Future (scripts can't do this)

The place file already has it on. If you use your own place, or it ever looks flat:

1. In Studio, open the **Explorer** window (View tab > Explorer).
2. Click **Lighting**.
3. In the **Properties** window (View tab > Properties), find **Technology**.
4. Click the value and pick **Future**.
5. To actually see it in Studio: File > Studio Settings > Rendering, and set
   **Editor Quality Level** to the highest level. Also check that your Roblox graphics
   quality isn't set very low.

## What the Output window should say

Open **View > Output** before you press Play. When everything works you see these
lines (your name instead of `Name`). If a line says **FAILED**, copy the lines
under it and send them to me. That part broke, but the rest of the screen keeps working.

When you press Play:

```
[MochiMoon] Lobby built!
[MochiMoon] Server ready!
[MochiMoon] Name joined!
[MochiMoon] screen part ready: Hands
[MochiMoon] screen part ready: HUD
[MochiMoon] screen part ready: Waiting room UI
[MochiMoon] screen part ready: Fades + loading screen
[MochiMoon] screen part ready: Dialogue box
[MochiMoon] screen part ready: Menus, leaderboard, NPC life, Mochi Catch
[MochiMoon] screen part ready: Title screen
[MochiMoon] Title screen open (camera film running)
[MochiMoon] screen part ready: Open the title screen
[MochiMoon] Screen UI connected to the server
[MochiMoon] NPC ready: fumiko   (one line for each lobby person)
```

Then, step by step:

| You do this | You should see |
| --- | --- |
| Click Start, then Play Alone | `Flying the camera into your eyes` |
| Press E on a person | `E pressed: Talk (Fumiko) by Name`, `screen got: lobbyDialogue`, `Dialogue box opened` |
| Press E on an arcade machine | `E pressed: Play Mochi Catch (Arcade) by Name`, `screen got: arcade`, `Mochi Catch started` |
| Press E on a cushion | `E pressed: Sit (Cushion) by Name`, `Name sat down on a cushion` |
| Walk into a waiting room | `Name joined waiting room: Table for 2 ...`, `Waiting card shown: Table for 2` |
| Wait for the countdown | `Countdown finished at Table for 2 ...`, `screen got: loading`, `Started a party game ...`, `Put away 1 lobby snack(s) for Name` (only if you had snacks), `Teleporting 1 player(s) to café world #1`, `screen got: fade`, `screen got: title` |
| A customer comes in | `Customer Hana ordered HoneyLatte`, `Order tickets on screen: 1` |
| Serve the right drink at the counter | `Name served HoneyLatte to Hana` |
| Finish the story | `Showing ending card: ...`, `Ending card shown: ...`, then after Continue: `Ending card closed`, `Gave back ... lobby snack(s)` |

## The lobby map

```
                 [Table for Two] [Three] [Four] [Five]        <- waiting rooms (north)
                  |        |        |        |
            ------------ lawn path ------------
                              |
  [Koi pond + bridge] ======= (big tree) =========+========= [Shrine]
                              |                  :
                              |             [Break Room]
        Ramune       |       Shaved Ice
        Taiyaki      |       Dango           <- stalls on both sides of Sakura Street
        Sakura Goods |       Premium
                              |
                       "Sakura Street" gate
  [Leaderboards] ------ (spawn plaza) ------ [Lantern Fund + Pip]   <- you start here (south)
```

= is a cobble path, : is stepping stones. Every area has a path from the spawn.
Signs stand only where the paths to far places leave the crossroads
(Koi Pond, Shrine, Waiting Rooms).

Every building uses the Sakura Goods style: wooden deck, cream plaster wall, slate roof,
a hanging wooden sign with plain English on it. Colours: soft cream, warm wood, muted pink.
There is no Japanese writing anywhere (signs, banners and clothes are plain or English).

## Lobby people's outfits (catalog slots)

Each person is dressed from parts by default. To use real catalog items instead, open
`src/server/Config.lua` and fill in `Config.NPC_LOOKS`. Copy the number from an item's web
address (`roblox.com/catalog/12345678/...`). Leave a slot at `0` to keep the built version.
Only use items with **no writing** on them.

| Person | What they wear (built version) | Slots |
| --- | --- | --- |
| Fumiko (Sakura Goods) | cream blouse, soft pink apron, low bun with a flower pin | `shirt`, `pants`, `hair`, `face`, `accessories` |
| Pip (Lantern Fund) | oversized mustard sweater, shorts, messy hair, paper lantern charm on his belt | same |
| Mr. Sato (shrine) | plain dark jacket, trousers, grey hair, tired kind eyes | same |
| Grandma Ume (shrine) | plum cardigan, long skirt, white bun, little bell charm, feather duster | same |
| Hina (koi pond) | light blue hoodie, rolled jeans, ponytail, fishing cap pushed back | same |
| Daichi (Break Room) | faded tee with a moon print (no words), cargo shorts, headband, sneakers | same |
| Kenji (walking the street) | delivery cap, carrying a box | same |

`accessories` is a list, e.g. `{ 1234567, 7654321 }`. If an ID won't load, the game warns in
the Output window and uses the built look instead.

## Easy spots to edit

| What | Where |
| --- | --- |
| All story text and dialogue (lobby people too) | `src/server/StoryData.lua` |
| Your pictures (logo, buttons, posters, arcade) | `ART` in `src/server/Config.lua` |
| Group ID, rewards, donations, arcade petals | `src/server/Config.lua` |
| Music IDs | `MUSIC` list at the top of `src/client/ClientUI.client.lua` |
| Sound effect IDs (and Grandma Ume's humming, `SOUNDS.hum`) | `SOUNDS` list right under it |
| Lobby people's catalog outfits | `NPC_LOOKS` in `src/server/Config.lua` |

Any line marked **DRAFT** is placeholder writing. Rewrite it however you like.
After editing, run `python3 tools/build.py` (or ask Claude to) to rebuild the `.rbxlx`.

## Placeholders (cream cards until you add a picture)

Upload a picture (Creator Hub > Development Items > Decals, or Studio's Asset Manager),
copy its ID number, and paste it into `Config.ART` in `src/server/Config.lua`.

| Name you'll see | Slot | Draw it at | Where it shows |
| --- | --- | --- | --- |
| Mochi Moon logo | `ART.logo` | 1200 x 600, transparent background | Title screen, top middle |
| Start button | `ART.startButton` | 600 x 200, transparent background | Title screen |
| Play Alone card | `ART.soloCard` | 480 x 600 | Title screen, after Start |
| With Friends card | `ART.friendsCard` | 480 x 600 | Title screen, after Start |
| Milo poster photo | `ART.miloPoster` | 400 x 500 | The MISSING poster on the notice board |
| Waiting room scroll | `ART.hutScroll` | 300 x 900 | Hanging scroll in every waiting room |
| Arcade sign | `ART.arcadeMarquee` | 1024 x 256 | Top of both arcade machines |
| Arcade attract screen | `ART.arcadeScreen` | 512 x 384 | Arcade machine screens |
| Mochi Catch: mochi | `ART.mochiPiece` | 128 x 128, transparent background | The falling mochi in the game |
| Mochi Catch: basket | `ART.basketPiece` | 256 x 128, transparent background | The basket you move |
| Mochi Catch: background | `ART.arcadeBackdrop` | 1024 x 768 | Behind the game |
| Dialogue box | `ART.dialogueBox` | 600 x 200 PNG, 9-slice (keep 48 px corners, plain middle) | Behind every line of dialogue |
| Ending picture | `ART.endingCard` | 1600 x 900 | The big picture on the ending card |

## Hand animations

Your hands are copies of your own avatar's hands and lower arms (your skin tone, and your
shirt if you wear a classic shirt). They only appear while you're doing something.

In Studio, click the **Hand test** button (bottom right, Studio only) to preview each one:

| Button | What it should look like (for a hand-made version later) |
| --- | --- |
| brew | Right hand holds a cup under the machine, left hand presses a button, cup fills, cup comes back |
| pour | Right hand holds a cup, left hand tips a milk bottle over it |
| grab | Right hand reaches forward and comes back carrying a plate of mochi |
| serve | Right hand sets what it's holding down in front of you, lets go, lowers |
| mix | Left hand holds a bowl, right hand whisks in circles |
| bake | Both hands carry a tray forward into an oven and pull back empty |
| clean | Right hand wipes in circles with a cloth, left hand rests on the counter |
| drawer | (for Stage 3) reach out, grab a drawer handle, slide it open |
| pickup | (for Stage 3) reach down, pick up a key, hold it up |
| readNote | (for Stage 3) pick up a note and hold it up to read |
| hold cup / key / note | Shows each held item in the hand |

To replace these with real ones, someone animates a first-person arms rig in the
Animation Editor (one animation per row, same names) and sends Claude the animation IDs.

## Things you can change

- **Group reward**: put your group's number in `Config.GROUP_ID` (from the group's web address).
- **Donations**: make Developer Products (your game > Monetization > Developer Products) and paste
  their IDs into `Config.DONATIONS`. While an ID is 0 it says "coming soon".
- **Gamepasses**: make them on the Creator Hub (your game > Monetization > Passes) and paste each
  pass ID into `StoryData.GamePasses`.
- **Leaderboards** use real saved data once the game is published (in Studio, turn on
  Game Settings > Security > Enable Studio Access to API Services). Until there is data they
  show sample names marked "(sample)". Set `Config.SHOW_SAMPLE_LEADERBOARD = false` to hide them.

## Coming next

- **Stage 3, the café**: Theo's office (writing, sitting, reading papers, sometimes walking out
  to talk to you), a lived-in apartment full of trinkets, a real calendar and framed photos, a
  vending machine, a plain wooden OPEN sign, wooden signs on every shelf and appliance, upgrades
  you buy by walking up to them, and the hand animations for drawers, keys and notes.
- **Stage 4, Chapter 1 cutscenes**: the camera cuts between close-ups and over-the-shoulder
  shots, and characters turn their heads, gesture and react. It opens with a quiet intro on the
  way to school where something is clearly wrong (implied only, never shown).
- **Later**: flashlight, revives for 25 Robux, hint pack, and a Shop button in the lobby menu.

## Testing with friends in Studio

Go to **Test > Clients and Servers** and pick 2 players. Then press **Start**.

## Files

```
src/server/GameServer.server.lua   game flow, lobby, rewards, leaderboards, sessions, dialogue
src/server/StoryData.lua           all story text, menu, endings, shop items, lobby people's lines
src/server/Config.lua              group ID, rewards, donations, arcade, your pictures (ART)
src/server/CafeWorld.lua           builds the café, the street outside and the bedroom
src/server/Lobby.lua               builds Sakura Street
src/server/People.lua              lobby people (Roblox-style characters with idle animations)
src/server/Build.lua               building helpers (trees, lanterns, signs...)
src/client/ClientUI.client.lua     everything on screen
tools/build.py                     makes paste-into-studio/ and MochiMoonCafe.rbxlx
```
