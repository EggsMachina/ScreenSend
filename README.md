# ScreenSend

**Game opened on the wrong screen? Window stuck on a TV that's turned off? Win+Left doing nothing?**

ScreenSend is a tiny Windows tray app that fixes two annoyances of multi-monitor setups:

1. **Choose where new windows open:** always your main monitor, always your second monitor, or the normal Windows behavior.
2. **Send any window to any screen with one key, fullscreen games included.** `Ctrl+Alt+Shift+2` sends the window you're using to screen 2. Map it to a G-key or mouse button and you have a "play this on the TV" button.

It never fights you. Drag any window anywhere and it stays put.

---

## Why this exists

Windows remembers where each app was last closed and reopens it there. That's fine until the "there" is a TV that's switched off. A TV that's off but still plugged in over HDMI usually still counts as a connected monitor, so apps keep opening on a screen you can't see.

The usual fixes don't always work:

| Fix | Problem |
|---|---|
| `Win+Left` / `Win+Right`, `Win+Shift+Arrow` | Ignored by fullscreen games, custom-drawn apps, and apps running as administrator |
| `Shift+right-click` the taskbar → Move | Missing for many apps |
| "Make this my main display" | Only applies to apps that have never saved a position |
| `Win+P` → PC screen only | Works, but turns the other screen off completely |

ScreenSend moves windows directly, so it works on all of those.

## Install

1. Download `ScreenSend.exe` from the [Releases](../../releases) page. Or, if you have [AutoHotkey v2](https://www.autohotkey.com/), download `ScreenSend.ahk` instead.
2. Run it. A tray icon appears near the clock.
3. Right-click the tray icon → **Start with Windows** if you want it to run automatically. Windows asks for admin permission once. That lets ScreenSend move apps that run as administrator, and start silently at sign-in.

> **SmartScreen / antivirus warning:** ScreenSend isn't code-signed, so Windows may say it's from an unknown publisher, and some antivirus tools flag compiled AutoHotkey programs in general. `ScreenSend.ahk` is the full, readable source. Read it, or run it directly with AutoHotkey, if you'd rather not trust the `.exe`.

## Using it

### Where new windows open

Right-click the tray icon:

```
New windows open on:
    ● Main monitor
    ○ Second monitor
    ○ Wherever Windows remembers      ← default, changes nothing
```

- **Main monitor:** every new window opens on your main display, even if the app remembers another screen.
- **Second monitor:** every new window opens on your second display. If only one screen is connected (say, a laptop off its dock), windows open on the main one.
- **Wherever Windows remembers:** normal Windows behavior. Only the hotkeys are active.

This only applies when a window **first opens**. After that you're free to drag it anywhere.

### Hotkeys

| Keys | What it does |
|---|---|
| `Ctrl+Alt+Shift+1` … `9` | Send the active window to that screen |
| `Ctrl+Alt+Shift+0` | Show each screen's number |
| `Ctrl+Alt+C` | Center the active window on its screen |

Screen numbers match **Windows Settings → System → Display**. Press `Ctrl+Alt+Shift+0` to see them on screen.

Fullscreen windows are stretched to fill the new screen. Normal windows keep their size and are centered.

### Map it to a keyboard or mouse button

In your keyboard or mouse software (Corsair iCUE, Logitech G HUB, Razer Synapse, …), assign a button to the **shortcut / keystroke** `Ctrl+Alt+Shift+1`, another to `Ctrl+Alt+Shift+2`, and so on.

## Games

- **Borderless / windowed fullscreen:** works. If a game offers "Borderless" or "Fullscreen Windowed", use it.
- **Exclusive fullscreen:** Windows doesn't let other programs move these. Press `Alt+Enter` to drop to windowed, press the hotkey, then `Alt+Enter` again.
- **Resolution:** some games keep the resolution they started with. If the picture looks stretched or blurry on the new screen, set the resolution in the game's settings.
- **Anti-cheat:** some kernel anti-cheat systems (e.g. Riot Vanguard) refuse to run alongside AutoHotkey-based tools. Moving a window isn't cheating, but if a game complains, exit ScreenSend from the tray before playing.

## Troubleshooting

- **A window won't move:** it's probably running as administrator. Use **Start with Windows** (runs ScreenSend with admin rights), or choose **Run as administrator** in the tray menu.
- **Wrong screen numbers:** run `ScreenSend.exe --list-screens` and include the output in a bug report.
- **Settings** are stored in `ScreenSend.ini` next to the program.

## Uninstall

Right-click the tray icon → uncheck **Start with Windows** → **Exit**, then delete the files.

## License

MIT. See [LICENSE](LICENSE).
