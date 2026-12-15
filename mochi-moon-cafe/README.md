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

## What's in the game

- **Animated title screen:** a bouncing bunny mascot, a sleepy moon, falling sakura petals, music, and the camera
  slowly flying around the lobby behind it. (Watch the bunny for a while... 👀)
- **1 Player:** jumps straight into the story. Progress is saved, so you can **Continue** later.
- **Play with Friends!:** takes you to **Sakura Street**, a Japan-themed lobby with torii gates, lanterns, a pond
  and cherry trees. Walk into one of the 4 little party cafés (for **2, 3, 4 or 5 players**):
  - a **30 second** countdown starts
  - when a friend walks in, it **restarts**
  - when the café is **full**, it starts in 5 seconds
  - when the timer runs out, everyone inside gets teleported into the game together
- **Co-op:** friends share coins, anyone can make and serve orders, and story choices are a **vote**.
- Every group gets its **own copy** of the café, so lots of groups can play in one server.

## How to set it up in Roblox Studio (just 2 scripts!)

You only need the 2 files in the **`paste-into-studio`** folder.

1. Open **Roblox Studio**, then click **New** and **Baseplate**.
2. Click **View** at the top, then turn on **Explorer**, **Properties** and **Output**.
3. **Script 1:** In Explorer, hover over **ServerScriptService**, click the **+**, and pick **Script**.
   Delete the `print("Hello world!")` line that's already in it, then paste in **all** of `1-GameServer.lua`.
4. **Script 2:** In Explorer, open **StarterPlayer** (click its arrow), hover over **StarterPlayerScripts**,
   click the **+**, and pick **LocalScript**. Delete what's in it, then paste in **all** of `2-ClientUI.lua`.
5. **Prettier lighting (important!):** In Explorer, click **Lighting**. In Properties, find **Technology**
   and set it to **Future**. Scripts can't change this setting, so you have to do it yourself.
6. Click **Play** ▶️

The game deletes the default Baseplate and builds its own world, so don't worry about it.

**Check the Output window.** When it's working, you'll see:
```
[MochiMoon] Lobby built!
[MochiMoon] Server ready! 🌙
[MochiMoon] YourName joined!
[MochiMoon] Screen UI connected to the server!
```
If you see red text instead, copy it and send it over.

### Testing "Play with Friends" in Studio
Go to the **Test** tab, set the player count to **2**, and click **Start** (next to "Clients and Servers").
Studio opens 2 player windows. Pick "Play with Friends!" in both and walk into the same café.

### Adding music 🎵
At the very top of `2-ClientUI.lua` there's a `MUSIC` list. In Studio: **Toolbox**, then **Creator Store**, then **Audio**.
Search for things like "cute lofi", "cozy cafe", "music box" or "horror ambience". Right-click a sound,
pick **Copy Asset ID**, and paste the number between the quotes. Empty slots just play no music.

### Optional
- **Saving progress:** Publish the game (File, then Publish to Roblox). Then go to Game Settings, then Security,
  and turn on **Enable Studio Access to API Services**.
- **Max players:** On the Creator Hub, set the server size to something like **20** so friend groups can join.
  Friends join your server by clicking **Join** on your profile.
- **Maturity label:** this has horror themes, so fill out the **Experience Questionnaire** on the Creator Hub honestly.

## How to play
- Walk up to things and press **E** (or tap the button on mobile).
- A customer orders something (look above their head).
- Go behind the counter and hold **E** at the right station: ☕ espresso machine, 🍓 fridge, or 🍡 mochi tray.
- Go back to the **counter** and press **E** to serve. 🪙
- Buy upgrades from the menu boards on the right wall.
- Click or tap the dialogue box to continue. Your choices matter!
- Look at the photo wall, your locker, and the camera. They change as the days go on.
- You can sit on the chairs. 🪑

## Making it yours
- **Change the story:** everything is in `src/server/StoryData.lua`.
- **Change the look:** the café is in `src/server/CafeWorld.lua` and the lobby is in `src/server/Lobby.lua`.
- After editing anything in `src/`, run `python3 tools/build.py` to rebuild the 2 paste-in files.
- **Make it even more realistic:** the world is built from parts by code. For the most realistic look, grab free
  models from the Toolbox (search "cafe counter", "anime cafe", "sakura tree", "japanese lantern") and place them
  around the café. Use the café that gets built as a guide.

## Ideas for later
- Theo walking around the bedroom during the escape (a hide-and-seek chase!)
- Hair and outfits for Theo, Milo and customers (needs accessory IDs from the Creator Store)
- More upgrades (bigger café, more menu items, a cat café corner 🐱)
- A "New Game+" where Theo remembers you from your last playthrough 👀
