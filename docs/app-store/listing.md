# App Store listing for My Land 1.0

Copy each block into the field with the same name in App Store Connect.

## Name (up to 30 characters)

```text
My Land
```

If that name is taken:

```text
My Land: Notch Tools
```

## Subtitle (up to 30 characters)

```text
Music, timer & files up top
```

## Promotional text (up to 170 characters)

```text
Give your MacBook's notch a job. Control your music, run a focus timer, keep files close and jot down a note, all by moving the pointer to the top of the screen.
```

## Description (up to 4,000 characters)

```text
My Land turns the notch on your MacBook into a small, useful space. Move the pointer onto it and it opens. Move away and it closes.

MUSIC
See the cover, title and progress of what's playing in Apple Music. Play, pause, skip or jump to another part of the song. The open island takes on the colors of the cover.

TIMER AND FOCUS
Start a timer for 1, 5, 10 or 25 minutes, or a focus session: four rounds of 25 minutes with 5-minute breaks. The time left stays visible beside the notch.

FILE SHELF
Drag files to the notch to keep them close. Drag them out when you need them, double-click to open them, or send them all with AirDrop. Your originals are never copied, moved or deleted.

CLIPBOARD HISTORY
Turn it on to get back the last 20 texts you copied. They are kept in memory only, and text that password managers mark as private is skipped.

QUICK NOTE
Click and type. Your note saves by itself.

QUICK ACTIONS
Keep the display awake, mute your microphone, or take a screenshot of an area.

AT A GLANCE
See when you connect power or headphones, and when the battery runs low. Open the system tab for live processor and memory graphs.

PRIVATE
No account, no ads and no tracking. If Music doesn't provide a cover, the song title and artist are sent to Apple to find it. Nothing else is sent over the internet.

GOOD TO KNOW
- Requires macOS 14 or later.
- On a Mac without a notch, a small floating pill appears at the top of the main display while something is active, or when you drag a file there.
- Music controls work with Apple's Music app only.
- My Land lives in the menu bar and has no Dock icon.
- macOS asks for permission before My Land can control Music or take screenshots.
- Some external microphones can't be muted by apps.
```

## Keywords (up to 100 bytes)

```text
notch,menu bar,focus,pomodoro,clipboard,shelf,note,screenshot,battery,widget,player,mute,awake,cpu
```

## Links

| Field | Address |
| --- | --- |
| Support URL | https://github.com/hirenvyas/My-Land/issues |
| Privacy Policy URL | https://github.com/hirenvyas/My-Land/blob/main/PRIVACY.md |

The privacy policy link works once `PRIVACY.md` is on `main`.

## Other fields

| Field | Suggested answer |
| --- | --- |
| Primary category | Utilities |
| Secondary category | Productivity |
| Copyright | 2026 Hiren Vyas |
| Age rating | Answer "No" or "None" throughout; the app has no such content |
| Sign-in required for review | No |

## App privacy answers

Suggested answer: **Data Not Collected**.

The developer receives nothing. The one request, a song title and artist sent to Apple's iTunes Search, is used only to answer that request. Apple's definition of "collect" leaves out data that isn't kept longer than needed for that. You make this declaration to Apple, so read the definition in App Store Connect before you confirm it.

## Review notes (up to 4,000 bytes)

```text
My Land is a menu bar app without a Dock icon. No account is needed.

HOW TO OPEN IT
1. Launch the app. A palm island icon appears in the menu bar.
2. On a MacBook with a notch, move the pointer onto the notch and wait a moment. The island opens with five tabs: Home, File shelf, Clipboard, Note, and CPU and memory.
3. On a Mac without a notch, the island is hidden while idle. Click the menu bar icon and choose Start Timer > 5 min. A small pill appears at the top center of the main display. Move the pointer onto it to open the island.
To quit, click the menu bar icon and choose Quit My Land.

HOW TO TEST THE MAIN FEATURES
- Music: play a song in Apple's Music app and allow access when macOS asks. The cover appears beside the notch, and the controls are on the Home tab.
- File shelf: drag a file from Finder to the notch and drop it.
- Clipboard: open the tab and click Turn On. It is off by default.
- Screenshot: on the Home tab, click Screenshot. While music shows, first point at the quick actions button to the right of the music controls. Allow Screen Recording when macOS asks, then reopen the app and click Screenshot again. Drag to select an area, or press Esc to cancel.
- Alerts: the menu bar menu has previews for the charging and headphones alerts.

WHY THE APP NEEDS ITS ENTITLEMENTS
- Scripting targets and Apple Events (com.apple.Music, playback and library.read): show the current song and its cover, and control playback. No other app is controlled.
- User-selected files and app-scoped bookmarks: open files the user dropped on the shelf, also after a restart.
- Pictures folder: save the user's screenshots in Pictures > My Land Screenshots.
- Outgoing network connections: if Music doesn't provide a cover, find it with Apple's iTunes Search API.

Screen Recording is used only when the user clicks Screenshot and selects an area. The app mutes the microphone through the system's mute or input level setting and never records audio.
```

## Before you submit

- Check that you're happy with GitHub issues as the public support page. App Store Connect also asks for your own contact details for App Review.
- Take real screenshots at 1280 × 800, 1440 × 900, 2560 × 1600 or 2880 × 1800. Don't use the drawings from the README.
- Know the risk with covers: Apple's terms for the iTunes Search API allow its artwork for promoting content in Apple's stores. If App Review objects, remove that lookup. Covers that Music provides itself would still show.
