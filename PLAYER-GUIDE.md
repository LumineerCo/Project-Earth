# Project Earth • The First Crossing

**LumineerCo | Offline single-player alpha 0.3.0**

A storm closed the ferry route. Get the four islands working together again, then decide how you want to live there. You start with $500, two apples and two bottles of water. Prices marked $ use game credits. Optional cosmetic previews show Indian rupee prices. **Real payments are disabled here. Do not send money.**

## Start playing

| Package | Start here |
|---|---|
| Android ARM64 test build | Install the APK on a compatible device and open **Project Earth Stories** in landscape. It installs separately from both earlier Android test apps and starts with its own save. You can keep your old versions. It is debug-signed for testing. No account is required. If Android blocks installation, use the web build or Godot source. |
| Windows x64 | Extract the whole ZIP to a new folder. Run ProjectEarth.exe. The alpha has no publisher signature. |
| Linux x64 | Extract the ZIP. Open a terminal in that directory and run `chmod +x ProjectEarth.x86_64 && ./ProjectEarth.x86_64`. |
| Web | Extract all files together. Serve the folder over HTTP. On Android with Termux, run `pkg install python`, then from the extracted folder run `python -m http.server 8080 --bind 127.0.0.1`. Open [the local game](http://127.0.0.1:8080/) in a WebGL 2 browser. Keep the server running while playing. |

## Create your player

1. Select **Start your journey**. For an existing save, select **Continue** to keep it. **New journey** replaces your current progress when you begin.
2. Choose **Male** or **Female**. Tap a style to cycle through choices. Check your character from all sides with **Rotate** and **Closer look**.
3. Tap **Name** and use 2–18 characters. Your initial choice is free. In a running game, open **Phone → Character** to edit your name. Saving a different name uses one of two free changes for this journey. Editing the same name or backing out costs nothing. After both changes, only the name locks.
4. **Match a selfie** is optional. Use an upright, front-facing JPG or PNG of yourself with your face centered, hair near the top and clothing below. Photo limits are 8 MiB, 16 million pixels, 6,000 pixels on either axis and a minimum of 64 pixels per side. Export a smaller copy if needed. The game samples colors locally, chooses skin, hair and fabric presets and discards the photo. It does not reconstruct your face or choose a gender. Adjust the results yourself. If a picker or keyboard is unavailable on your device, you can still choose the presets and keep the default name.
5. Press **Begin journey**. Later edits use **Save character**. **Back** discards the preview.

## Find what you need

| Open | What you can do |
|---|---|
| Phone → Stories | Meet a resident, make a choice and follow three stops. Use **Other actions** to access a service at the same stop. |
| Phone → Shop & pets | Inspect before buying. Use the same item page to store it or equip it again for free. |
| Phone → Skills & property | Check your vehicle, flat, café, bank balance and skill progress. |
| Pause → Settings | Choose slow, normal or fast camera speed. Toggle tips, sound, shadows, relaxed needs or automatic stories. |
| Phone → Messages | Read recent actions, including the last story ending. |
| Pause → Save progress | Save before closing the app or changing tabs. |

**Auto-next** starts a new local story after you finish one. Turn it off to stop the chain. Accepting a job temporarily gives it priority over stories. Finish or cancel your shift and finish or skip your active story before flying. **Skip story** abandons progress on that side story without a payout. The ferry campaign stays available. Speak to a resident on different days to earn friendship gifts when there is room in your bag.

## Shop with earned credits

| Item | Price | How to use it |
|---|---:|---|
| Trail collection | $75 | Switch clothes, shoes and hairstyle. Customize the color in Character. |
| Ember, a fox | $95 | Walk with one companion at a time. Pets stay off the road while driving. |
| Clover, a fawn | $125 | Equip Clover to replace Ember. Both remain yours. |
| Flower planters | $90 | Buy the Garden flat first, then visit its entrance. |
| Voyager touring EV | $420 | Buy the compact EV first. Store the Voyager to drive the original. Paint and charge are shared. |

The optional Aurora and Sunset finishes display ₹5 and ₹10. **Try them free** in the studio. Returning to the collection leaves your saved colors untouched. These previews carry no gameplay bonuses. No payment app opens in the test version.

## See the new streets

Drag across the road to orbit around your character. Drag up or down to change the height of your view. You can steer with your left thumb and look around with your right. **Center** moves the camera behind you. Use **View** for a clear look at the world. Dragging still rotates the camera, and a tap brings the buttons back.

Walk to a **Nature trail** for foxes, deer and birds. Buy a car at **Motor works** and use the wheel or pinch to pull back for a wider shot. If your phone gets hot, pause, open **Settings** and turn sun shadows off.

## Your first shift

1. After **Begin journey**, you start beside the mint Dispatch ring. Tap **Dispatch** or press **E**, then choose **Courier**.
2. Follow the gold arrow northwest. To go around buildings, use the map to pick the westbound road and then turn north. The map stays north-up as you turn. Your first stop is Old Town Market. Stand inside or near the mint ring, interact and choose **Complete Courier stop**. Your wallet should read **$625** before shopping.
3. Visit **Signal Pier** on Nova City's east coast. Recover the ferry log. Then go to **Air terminal** and take a free flight. Complete or cancel your shift before flying. Finish or skip any active phone story too.
4. Visit **Coral Light** in Harbor Bay and **North Relay** in Summit Peak. At **Willow Farm** in Greenfield, plant seedlings, close menus for 20 seconds of active play and return to harvest.
5. After all four islands are connected, fly to Nova City and visit **Dispatch**. Choose **Launch the ferry**. The crew pays $600 once. You can keep playing after the ending.

## Controls

| Action | Keyboard | Touch or mouse |
|---|---|---|
| Move relative to your view | WASD or arrows | Drag the lower-left stick |
| Look around | Drag with the left mouse button or use Q and F to turn | Drag anywhere away from a button or stick |
| Zoom | Scroll wheel | Pinch with two fingers away from controls |
| Look behind your character | R | Center |
| Hide the interface | C, then C again to return | View, then tap the scene to return |
| Run | Hold Shift | Toggle Run |
| Jump or briefly brake | Space | Jump or Brake |
| Interact | E | Gold button near a ring or resident |
| Call or store your car | V | Car or Exit |
| Map, bag and phone | M, I, P | Tap the matching button |
| Pause or back | Esc | Pause, Back or Android back |
| Select a menu item | Arrows then Enter | Tap the item |
| Save | F5 | Pause → Save progress |

Use the map to pin any destination. **Track story or shift** removes the pin. Gold is your target, mint is your location and the numbered list identifies destinations. The gold arrow rotates with the camera and points directly at the target. Choose streets that go around buildings.

## Staying in business

- **Jobs** pay $125 for a courier route, $210 for a two-stop survey, $265 for a taxi run or $185 for a mechanic shift, plus skill bonuses. Buy a $350 car before taxi work. Call it at both taxi stops.
- **Travel and recovery** are free at the terminal, clinic and charger. If you run out of charge, walk to Motor works. If a job gets in the way, cancel it on the phone. You keep your existing money.
- **Food** is available at the market and café. Use supplies from your bag. Pause → Settings → Relaxed needs reduces survival pressure. Disable sun shadows if the game runs slowly.
- **Housing** costs $850 or $20 for a night's rest. A $120 kitchen restores food and water when resting in your own flat. Benefits carry across islands.
- **Business** costs $1,200. After purchase or collection, work another paid shift and wait until a later game day before claiming $120. Repeated sleeping alone earns nothing.
- **Exploration** includes five bird records per island. Visit a nature trail and spend an in-game hour per observation. Your phone tracks the journal.

## Progress and feedback

One local journey autosaves after most actions and every 30 seconds of active play. Save before exiting. Continue can recover the preceding checkpoint if the current file is damaged. Starting a new journey replaces progress. Changing devices, clearing site data or uninstalling can lose the save. Keep the same browser and origin for web play. A future Android build with a different test signing key may require a fresh installation.

For a bug report, record the build number, device, island, nearest service, current job, expected result, actual result and whether Continue recovered progress. Avoid including personal data. This alpha has no cloud sync or built-in reporting.
