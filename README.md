# Typing — zen typing practice for Omarchy

A typing practice window for the [Omarchy](https://omarchy.org) shell,
in the spirit of monkeytype's stripped-down look: an endless stream of
random words in a theme-colored window. No timer, no WPM, no stats —
Esc and it's gone.

![Preview](preview.png)

Colors and font come from the shell's theme singletons, so the window
always matches your active Omarchy theme — including live theme
switches. It is a regular window (class `org.quickshell`, title
`Typing`): Hyprland tiles it on the focused workspace next to your other
windows, and `SUPER W` closes it like any other. To float it instead,
add a window rule matching that class and title.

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
| Backspace      | erase within the current word                 |
| Ctrl+Backspace | erase the whole current word                  |
| Tab            | restart with a fresh stream                   |
| Esc            | close                                         |

## License and dependencies

GPL-3.0 (see [LICENSE](LICENSE)).

The plugin has no runtime dependencies beyond the Omarchy shell itself.
`words.json` is derived from monkeytype's `english_10k` word list
([monkeytypegame/monkeytype](https://github.com/monkeytypegame/monkeytype),
GPL-3.0): lowercased, deduplicated, restricted to ASCII letters,
frequency order preserved.

## Development note

The shell's hot reload updates the plugin registry on save, but does
**not** remount the already-mounted `keepLoaded` instance — it
keeps running the old code. After editing `Typing.qml`, apply with:

```bash
omarchy restart shell
```
