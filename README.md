# pmg.typing

Zen typing practice overlay for the [Omarchy](https://omarchy.org) shell,
in the spirit of monkeytype's stripped-down look: an endless stream of
random words on a bare theme-colored background. No timer, no WPM, no
stats — Esc and it's gone.

## Usage

```bash
omarchy-shell shell toggle pmg.typing '{"poolSize": 1000}'
```

`poolSize` picks the top-N most frequent words from the embedded English
list (max 9944). Omit the payload for the default of 1000.

Suggested Hyprland binding (`~/.config/hypr/bindings.lua`):

```lua
o.bind("SUPER + SHIFT + T", "Typing practice",
  [[omarchy-shell shell toggle pmg.typing '{"poolSize": 1000}']])
```

## Keys

| Key            | Action                                        |
|----------------|-----------------------------------------------|
| any letter     | type; correct = foreground, wrong = red       |
| Space          | next word (always advances, even incomplete)  |
| Backspace      | erase within the current word                 |
| Ctrl+Backspace | erase the whole current word                  |
| Tab            | restart with a fresh stream                   |
| Esc            | close                                         |

Colors and font come from the shell's theme singletons, so the overlay
always matches the active Omarchy theme. The card opens centered on the
monitor Hyprland has focused at summon time.

## Development note

The shell's hot reload updates the plugin registry on save, but does
**not** remount the already-mounted `keepLoaded` overlay instance — it
keeps running the old code. After editing `Typing.qml`, apply with:

```bash
omarchy restart shell
```

## Word list

`words.json` is derived from monkeytype's `english_10k` list
(https://github.com/monkeytypegame/monkeytype, GPL-3.0), lowercased,
deduplicated, restricted to ASCII letters, frequency order preserved.
