# Font credits

Each font file of the game is in this table. Add a line when you add a font.

| File | Use | Source | Author | License |
| --- | --- | --- | --- | --- |
| `poppins/Poppins-Regular.ttf`, `Poppins-Bold.ttf`, `Poppins-Italic.ttf`, `Poppins-BoldItalic.ttf` | The font of the game (menus, HUD, settings, journal) | Google Fonts, https://github.com/google/fonts/tree/main/ofl/poppins (downloaded on 2026-12-08) | The Poppins Project Authors (Indian Type Foundry) | SIL Open Font License 1.1 (`poppins/OFL.txt`) |
| `playfair_display/PlayfairDisplay-Variable.ttf` | The font of the dialogue balloon | Google Fonts, https://github.com/google/fonts/tree/main/ofl/playfairdisplay (the file `PlayfairDisplay[wght].ttf`, downloaded on 2026-12-08, with a new name) | The Playfair Display Project Authors (Claus Eggers Sørensen) | SIL Open Font License 1.1 (`playfair_display/OFL.txt`) |
| `playfair_display/PlayfairDisplay-Italic-Variable.ttf` | Italic text in the dialogue balloon | The same folder (the file `PlayfairDisplay-Italic[wght].ttf`, with a new name) | The same | The same |

- The font files are not changed. Only the names of the two Playfair Display files are different, because a name with `[` and `]` can give problems in a resource path.
- The license asks that each `OFL.txt` stays with its font files.
- `game_theme.tres`, `playfair_bold.tres` and `playfair_bold_italic.tres` are not font files. They use the files above.
- The other `.tres` files in this folder use fonts of the computer (see `README.txt`).
