# Typing — zen typing practice for Omarchy

A typing practice overlay for the [Omarchy](https://omarchy.org) shell,
in the spirit of monkeytype's stripped-down look: an endless stream of
random words in a theme-colored window. No timer, no WPM, no
stats — Esc and it's gone.

![Preview](preview.png)

Colors and font come from the shell's theme singletons, so the overlay
always matches your active Omarchy theme — including live theme
switches. It opens as a regular window (class `org.quickshell`, title
`Typing`) that Hyprland tiles on the focused workspace like any other;
add a window rule if you'd rather have it float.

## Install

```bash
omarchy plugin add https://github.com/Piemme99/omarchy-typing.git --enable
```

Then bind it to a key in `~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + SHIFT + T", "Typing practice",
  [[omarchy-shell shell toggle io.github.piemme99.typing '{"poolSize": 1000}']])
```

Or summon it manually:

```bash
omarchy-shell shell toggle io.github.piemme99.typing '{"poolSize": 1000}'
```

`poolSize` picks the top-N most frequent words from the embedded English
list (max 9944). Omit the payload for the default of 1000.

## Remove

```bash
omarchy plugin remove io.github.piemme99.typing
```

Then delete the Hyprland binding if you added one.

## Keys

| Key            | Action                                        |
|----------------|-----------------------------------------------|
| any letter     | type; correct = foreground, wrong = red       |
| Space          | next word (always advances, even incomplete)  |
| Backspace      | erase; on an empty word, go back to the previous one |
| Ctrl+Backspace | erase the whole word (previous one if empty)  |
| Tab            | restart with a fresh stream                   |
| Esc / SUPER+W  | close                                         |

## License and dependencies

GPL-3.0 (see [LICENSE](LICENSE)).

The plugin has no runtime dependencies beyond the Omarchy shell itself.
`words.json` is derived from monkeytype's `english_10k` word list
([monkeytypegame/monkeytype](https://github.com/monkeytypegame/monkeytype),
GPL-3.0): lowercased, deduplicated, restricted to ASCII letters,
frequency order preserved.

## Development note

The shell's hot reload updates the plugin registry on save, but does
**not** remount the already-mounted `keepLoaded` overlay instance — it
keeps running the old code. After editing `Typing.qml`, apply with:

```bash
omarchy restart shell
```
