# My Land

Turns the MacBook notch into something like the iPhone's Dynamic Island.

![Music in the open island](docs/images/home-music.png)

## How it looks

These pictures are drawn from the app's design with example content. They are not photos of the running app, so small details can differ on your Mac.

**Closed:** the island sits in the notch and grows only when something happens.

| | |
| --- | --- |
| Music plays<br>![Cover and sound bars beside the notch](docs/images/closed-music.png) | Music and a timer together<br>![Timer in a bubble beside the island](docs/images/closed-music-timer.png) |
| Timer<br>![Timer ring and time left](docs/images/closed-timer.png) | Charger connected<br>![Plugged in, 82%](docs/images/closed-charging.png) |
| Headphones connected<br>![AirPods Pro, On](docs/images/closed-headphones.png) | |

**Open:** move the pointer onto the notch.

| | |
| --- | --- |
| Home: quick actions while music plays<br>![Quick actions below the music](docs/images/home-actions.png) | Home: focus session<br>![Focus, round 2 of 4](docs/images/home-focus.png) |
| File shelf<br>![Files on the shelf](docs/images/shelf.png) | Dropping a file<br>![Let go to add](docs/images/shelf-drop.png) |
| Clipboard history<br>![Recently copied texts](docs/images/clipboard.png) | Note<br>![A quick note](docs/images/note.png) |
| CPU and memory<br>![CPU and memory graphs](docs/images/system.png) | |

To use your own screenshots, save them in `docs/images` with the same file names.

## Run it

You need macOS 14 or later and Xcode 16 or later.

1. Unzip, then double-click `MyLand.xcodeproj`.
2. Press **Cmd+R**. No Apple developer account is needed.
3. Look for the palm island icon in the menu bar. There is no Dock icon.

**To install it:** in Xcode choose **Product > Show Build Folder in Finder**, open **Products > Release**, and drag **My Land** to Applications. Up to version 0.5 the app was in the **Debug** folder. Don't use an old copy from there.

**Updating from MyLand or NotchIsland?** My Land is the same app with a new name. First quit the old one from its menu bar icon and delete it from Applications, so that only one runs. Your note, shelf and settings carry over, because the app's internal ID is still `com.example.NotchIsland`.

## Try it

Move the pointer onto the notch and wait a moment. The island opens, with five small tabs left of the camera.

| Tab | What it does |
| --- | --- |
| Home | Everything you need most. Cover, progress bar (click or drag to jump), music buttons, the timer, and **Focus**: four rounds of 25 minutes with 5 minute breaks. While music plays, the open island takes the colours of the cover. While music plays, the timer (left) and quick actions (right) are small buttons beside play. Point at one to open it below; move back up to close it. The quick actions: keep the display awake, mute the microphone for all apps, switch dark mode, and take a screenshot of an area |
| File shelf | Drag files to the notch and it opens by itself. Drag them out later, double-click to open, or send all with AirDrop. Only a link is kept: your files are never copied, moved or deleted |
| Clipboard | Off until you press **Turn On**. Keeps the last 20 texts in memory, never on disk. Click one to copy it again |
| Note | Click and type. It saves by itself, as plain text in the app's settings. Press Esc or click elsewhere to close |
| CPU and memory | Live values with a graph. It measures only while this tab is open, so the graph starts empty each time |

When music and a timer run together, the music stays in the notch and the timer moves to a small bubble beside it.

Headphones show an alert when the Mac's sound switches to or from them, Bluetooth or wired. The palm island icon has test alerts for charging and headphones.

To quit, use the palm island icon > **Quit My Land**. To run the tests, press **Cmd+U**.

## Battery

What the app does while the island is closed:

| When | Work |
| --- | --- |
| Nothing active | No timers and no drawing. macOS tells the app about mouse movement and battery changes. Movement away from the notch is ignored at once |
| Music plays | The sound bars are moved by macOS (Core Animation) at about 12 frames a second. They stand still in Low Power Mode and with Reduce Motion |
| A timer runs | One small redraw a second, or less often for the ring alone. One alarm at the end |
| Clipboard history is on | A counter is checked about once a second, not while the display is off |

The cover's glow is blurred once per song. Music and Spotify are asked for the position on a new song, and when the island opens after 30 seconds or more.

To see the real numbers, open **Activity Monitor > Energy** and look at **12 hr Power** for My Land. **Keep awake** costs far more than the app itself, because the display stays on.

## Permission and privacy

- With Music or Spotify, macOS asks if My Land may control the player. This is needed for the cover, position and buttons. Click **Allow**. macOS can ask again after a rebuild.
- **Dark mode** needs permission to control System Events. If you refused it, allow it in System Settings > Privacy & Security > Automation.
- **Screenshot** needs Screen Recording permission. Without it, the picture may show only the wallpaper. Restart My Land after allowing it. Pictures are saved in Pictures > My Land Screenshots and added to the shelf.
- Newer macOS versions may ask before an app reads the clipboard. You can change that in System Settings > Privacy & Security.
- Covers are downloaded from Spotify. For Apple Music, if the Music app doesn't give the cover, the song title and artist are sent to Apple's public iTunes search to find it.
- Password managers can mark copied passwords as private, and those are skipped. A password that isn't marked would be kept until you clear the list, switch the history off or quit.

## What has and hasn't been checked

Version 0.6 was written on Linux, which can't build or run a Mac app.

| Checked | How |
| --- | --- |
| Timer, alerts, music data, playback position, clipboard, shelf, usage, focus rounds, readable text on the cover glow, and size rules | 32 unit tests passed on Linux with Swift 6.2.4 |
| All Swift files | Type check against hand-written stand-ins for Apple's frameworks |

**Not checked:** a real Xcode build of 0.6 and everything added since 0.2 that needs a Mac: the glow, the timer bubble, the focus session, the four quick actions and the battery savings below. Version 0.2 was built and tried on a Mac by the project's owner. If Xcode shows an error, copy its text back into the project thread.

## Limits

- **Music:** only Apple Music and Spotify. Apple Music's scripting has had problems since macOS 26, so its cover or position may be missing.
- **Clipboard:** text only.
- **Headphones:** no AirPods battery level, because macOS gives apps no official way to read it.
- **Keep awake** stops the display from sleeping by itself. It doesn't stop sleep when you close the lid, and it ends when the app quits.
- **Mute mic** works on the microphone that is active when you click it, and stays on if you quit the app. Some external microphones can't be muted this way.
- **Sound bars** are decoration. They don't follow the audio.
- **Menu bar:** while an activity shows, the island covers a little of the menu bar beside the notch.
- **No notch:** a small floating pill appears at the top centre of the main display, only while something is active or a file is dragged there.
- **MacBook Pro with Apple's own Dynamic Island:** not supported. The two would overlap.
- Timers don't survive quitting the app, and the app doesn't open at login by itself.

## Where to change things

| What | File |
| --- | --- |
| Sizes | `MyLand/Core/IslandLayout.swift` |
| Which activity wins | `MyLand/Core/IslandPresentation.swift` |
| Animation feel | `motion(for:)` in `MyLand/Views/IslandView.swift` |
| Focus rounds and minutes | `MyLand/Core/FocusSession.swift` |
| Timer presets | `TimerRow.presets` in `MyLand/Views/HomePage.swift` |
| Hover delays | `MyLand/Window/IslandWindowController.swift` |
| App icon and menu bar icon | `MyLand/Assets.xcassets` |
| Colours and corners | `MyLand/Views/Theme.swift` |
