# screenshot-popup

Two Python scripts for niri:

- `screenshot`: bound to keys. Asks niri for a screenshot (`select`, `full`,
  `window`) and copies it to the clipboard; `ocr` runs tesseract on a selection
  and copies the text.
- `screenshot-popup`: GTK 4 app that watches `~/Pictures/Screenshots` and shows a
  draggable thumbnail of each new image (app-id `dev.local.ScreenshotPopup`).

`niri/screenshot.kdl` is the window rule, autostart and key bindings.

## Running and checking

No build and no tests. To check syntax without running anything:

```sh
python3 -I -c 'import ast,sys; [ast.parse(open(f).read(), f) for f in sys.argv[1:]]' screenshot screenshot-popup
```

To try it: `./screenshot-popup` in a niri session, then take a screenshot.
Install is `install -m 755 screenshot screenshot-popup ~/.local/bin/`.

## Things to keep in mind

- `screenshot-popup` runs as `/usr/bin/python3 -I` on purpose: PyGObject must
  come from the distro, and pip/virtualenvs are ignored. Don't add third-party
  Python dependencies.
- The folder `~/Pictures/Screenshots` is hard-coded in both scripts. Change both
  or neither.
- Sizes, timeout and colours are constants at the top of `screenshot-popup`
  (`THUMB_WIDTH`, `TIMEOUT`, `CSS`, ...). The colours are Gruvbox.
- Drags offer the image both as a file and as image data; chats, browsers and
  file managers each want a different one.
- The thumbnail must not steal focus. That is done by the niri window rule, not
  the code; if the app-id changes, `niri/screenshot.kdl` and the README must change too.
- Known problems are listed in README.md ("Known problems"). Fixing one means
  removing it from that list.
- niri only: it talks to `niri msg`.

## Style

Small and readable is the point (about 330 lines in total; the README tells
people to read it before running it). README.md is first person and short;
keep it that way. `dotfiles` pins this repo at a commit in its `install.sh`.
