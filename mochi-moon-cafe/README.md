# 🌙 Mochi Moon Café ☕

*A cute café tycoon... right?*

You get hired at an adorable café. Serve customers, earn coins, buy upgrades.
Theo, the owner, is SO sweet. He bakes you cake. He knows your favorite flavor.
There's a creepy hooded guy who keeps showing up and leaving you notes...

Day by day, things get a little off. Then you drink Theo's special tea, fall asleep, and wake up
in your bedroom. It was all a dream!

...right?

## The story (spoilers!)

| Day | What looks like is happening | What's REALLY happening |
|-----|------------------------------|-------------------------|
| 1 | Cute job, nice boss | Your apron already fits perfectly. How does he know your size? |
| 2 | Theo bakes you strawberry cake. A hooded weirdo leaves a "GET OUT" napkin | Theo knows your favorite flavor. The hooded guy is warning you |
| 3 | A stalker note on your locker. Theo says it's the hooded guy | **Theo wrote the note** so you'd let him walk you home |
| 4 | Theo gives you a necklace. The hooded guy (Milo) gets kicked out | Milo is a former barista who escaped. The camera points at your locker |
| 5 | Closing shift, just you and Theo. He makes you tea... | 😴 |
| 6 | You wake up at home. Phew, just a dream! | The window is painted on. It's a copy of your room, under the café. Escape before the timer runs out! |

**4 endings**, depending on your choices:
- 💚 **GOOD — Last Call**: escape after trusting Milo enough (3+ "Milo" choices). He's outside with the police.
- 🌙 **Closing Time**: escape on your own.
- 📱 **??? — Always Open**: escape while wearing Theo's necklace... it was a tracker.
- 💔 **BAD — Employee of the Month**: run out of time. Theo finds you.

Hidden choices: trusting the hooded guy adds Milo points. Wearing the necklace gives you **less time** to escape (120s instead of 180s).

## How to set it up in Roblox Studio (just 2 scripts!)

You only need the 2 files in the **`paste-into-studio`** folder.

1. Open **Roblox Studio**, then click **New** and **Baseplate**.
2. Click **View** at the top, then turn on **Explorer** and **Output**.
3. **Script 1:** In Explorer, hover over **ServerScriptService**, click the **+**, and pick **Script**.
   Delete the `print("Hello world!")` line that's already in it, then paste in **all** of `1-GameServer.lua`.
4. **Script 2:** In Explorer, open **StarterPlayer** (click its arrow), hover over **StarterPlayerScripts**,
   click the **+**, and pick **LocalScript**. Delete what's in it, then paste in **all** of `2-ClientUI.lua`.
5. Click **Play** ▶️

Names don't matter. Only the type (Script or LocalScript) and the folder matter.

**Check the Output window.** When it's working, you'll see:
```
[MochiMoon] World built! Waiting for a player...
[MochiMoon] YourName joined. Starting the story!
[MochiMoon] Screen UI connected to the server!
```
If you see red text instead, copy it and send it over.

The café gets built right in the middle of the baseplate, and the story teleports you where you need to be.

> For editing: the code is also split into smaller files in `src/` (the story text is in `src/ReplicatedStorage/StoryData.lua`).
> After changing those, run `python3 tools/build.py` to rebuild the paste-in files.

### Optional (but recommended)
- **Saving progress:** Home tab, then **Game Settings**, then **Security**, then turn on **Enable Studio Access to API Services**. (The game has to be published first: File, then Publish to Roblox.)
- **Single-player:** the story is made for one player at a time. Set **Max Players = 1** in the place's settings on the Roblox website (Creator Hub, then your game, then Places).
- **Maturity label:** this has horror themes, so fill out the **Experience Questionnaire** on Creator Hub honestly. It'll probably get a Mild or Moderate label.

## How to play
- Walk up to things and press **E** (or tap the button on mobile).
- A customer comes in and orders something (look above their head).
- Go behind the counter, then hold **E** at the right station (☕ Espresso, 🍓 Fridge, 🍡 Mochi).
- Go back to the **counter** and press **E** to serve. 🪙 Coins!
- Buy upgrades on the pink pads by the right wall.
- Click or tap the dialogue box to continue. Your choices matter!
- Look at the photo wall, your locker, and the camera. They change as the days go on.

## Making it yours
- **Change the story:** everything is in `StoryData`. Edit the text, add days, add choices.
- **Make it prettier:** the world is just placeholder blocks. You can build a real café in
  Studio and move the pieces around, or edit `WorldBuilder` (the colors are at the top).
- **Add sounds:** cute music for days 1-3 and creepy ambience for day 6 would make it 10x scarier.
  Get sounds from the Creator Store (Toolbox, then Audio) and play them in `ClientUI` when the mood changes.

## Ideas for later
- Real NPC character models instead of the blocky ones
- Theo walking around the bedroom in the escape (a hide-and-seek chase!)
- More upgrades (bigger café, more menu items, a cat café corner 🐱)
- A "New Game+" where Theo remembers you from your last playthrough 👀
