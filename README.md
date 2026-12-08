# screenshot-popup

KDE's Spectacle does a thing I like: you take a screenshot and a little thumbnail shows up in
the corner that you can drag straight into a chat. I wanted that on
[niri](https://github.com/YaLTeR/niri), so here it is, in two small Python scripts.

![A thumbnail appears in the corner for each new screenshot](img/demo.gif)

- `screenshot-popup` sits in the background and watches `~/Pictures/Screenshots`. Any new image
  there gets a thumbnail.
- `screenshot` is what I bind to keys. It asks niri for the screenshot and copies it to the
  clipboard. It also has an OCR mode that copies the text of whatever you select.

Heads up: Claude Code helped me write these, and it put this repo together. It's about 330
lines of Python in total, so it's quick to read before you run it.

## The thumbnail

![The thumbnail over a terminal](img/popup.png)

- Drag it into another app. It's offered as a file and as image data, so chats, browsers and
  file managers all take it.
- Left click opens the picture.
- Right click gets rid of it.
- Leave it alone and it goes away after 8 seconds. It waits while the mouse is over it.

It doesn't care who saved the image. niri's own `Print` key works just as well as the script.

## Taking screenshots

```sh
screenshot select   # pick an area
screenshot full     # the focused screen
screenshot window   # the focused window
screenshot ocr      # pick an area, copy its text
```

`ocr` runs `tesseract` on the selection, copies the text, and shows it in a `dunstify`
notification. If it finds no text it copies the image.

## Install

You need niri, `wl-clipboard`, and the system Python with PyGObject and GTK 4 (`python3-gobject
gtk4` on Fedora, `python3-gi gir1.2-gtk-4.0` on Debian/Ubuntu, `python-gobject gtk4` on Arch).
For `ocr`, also `tesseract` with English data and `dunst`.

PyGObject has to come from your distro. The popup runs `/usr/bin/python3 -I`, which ignores pip
and virtualenvs on purpose.

```sh
mkdir -p ~/.local/bin ~/Pictures/Screenshots
install -m 755 screenshot screenshot-popup ~/.local/bin/
```

Then the niri side. [`niri/screenshot.kdl`](niri/screenshot.kdl) has everything with comments;
the part that matters is the window rule, which makes the thumbnail float in the corner without
stealing focus:

```kdl
window-rule {
    match app-id=r#"^dev\.local\.ScreenshotPopup$"#
    open-floating true
    open-focused false
    default-floating-position x=16 y=16 relative-to="bottom-right"
    border { off; }
    shadow { on; }
}

spawn-at-startup "~/.local/bin/screenshot-popup"
```

![The thumbnail floating over two tiled terminals](img/desktop.png)

You also want `prefer-no-csd`, or GTK draws a title bar with buttons on top of the thumbnail.

My bindings, for reference: `Mod+Shift+S` select, `Mod+Ctrl+S` full, `Mod+Ctrl+Shift+S` window,
`Mod+Shift+O` ocr.

## Tweaking

The sizes, the timeout and the colours are constants at the top of `screenshot-popup`
(`THUMB_WIDTH`, `TIMEOUT`, `CSS` and friends). The folder is hardcoded to
`~/Pictures/Screenshots` in both scripts; if your niri `screenshot-path` points somewhere else,
change it in both.

## Known problems

- It's niri only. `screenshot` talks to `niri msg` and the placement is a niri window rule.
- If you cancel the selection with Escape, `screenshot` waits 30 seconds and then dies with a
  Python error. Harmless, but ugly.
- `screenshot` just grabs the newest file in the folder, so if something else writes there at
  the same moment it can pick the wrong one.
- OCR is English only.
- One thumbnail at a time. A second screenshot replaces the first.

The pictures here come from `demo/capture.sh`, which runs a throwaway niri with no screen, so
they aren't my desktop.

## Licence

MIT. See [LICENSE](LICENSE).
