# screenshot-popup: a draggable screenshot thumbnail for niri

Two small Python scripts for the [niri](https://github.com/YaLTeR/niri) Wayland compositor.
`screenshot-popup` shows a small floating thumbnail, like KDE's Spectacle does, every time a
new screenshot lands in `~/Pictures/Screenshots`. You drag it straight into a chat, a browser or
a file manager, click it to open the picture, or leave it and it goes away by itself.
`screenshot` is the key-binding side: it asks niri for a screenshot, copies it to the clipboard,
and has an OCR mode that copies the text of a selection instead.

> **Written with AI.** Claude Code (Anthropic's Claude) helped write these scripts, and it
> prepared this repository: this README, the capture script in `demo/`, the pictures and the
> tests listed under [What was tested](#what-was-tested). It was tested on one machine. Read the
> code before you rely on it; it is about 330 lines in total.

![A new screenshot appears as a thumbnail in the bottom-right corner, closes itself, and the next one appears](img/demo.gif)

## What it does

### `screenshot-popup`: the thumbnail

![The thumbnail, bottom-right, over a terminal](img/popup.png)

A small GTK 4 program that stays running in the background and watches
`~/Pictures/Screenshots`. When a new `.png`, `.jpg`, `.jpeg` or `.webp` file appears there, it
opens a floating window with a 260 pixel wide thumbnail of it. A niri window rule puts that
window in the bottom-right corner and keeps the focus where it was.

| Mouse | Action |
|---|---|
| drag (left button) | drag the screenshot into another app; it is offered both as a file and as image data |
| click (left button) | open the picture with `xdg-open`, and close the thumbnail |
| click (any other button) | close the thumbnail |
| pointer over it | it stays open |

- It closes by itself 8 seconds after it appears, or 3 seconds after the pointer leaves it.
- It also closes when a drag ends.
- There is one thumbnail at a time: a newer screenshot replaces the one on screen.
- It reacts to every new image in the folder, whoever saved it: this script, niri's own
  screenshot keys, or anything else.

You can also show a picture by hand: `screenshot-popup FILE`. If the daemon is already running,
the file is handed to it and the command returns at once.

### `screenshot`: taking the screenshot

```sh
screenshot select   # niri's interactive selection
screenshot full     # the focused screen
screenshot window   # the focused window
screenshot ocr      # a selection, read with tesseract; the text goes to the clipboard
```

The first three call `niri msg action screenshot`, `screenshot-screen` or `screenshot-window`
(the first two without the mouse pointer), wait for the new file to appear in
`~/Pictures/Screenshots`, and copy the image to the clipboard with `wl-copy`. The thumbnail is
`screenshot-popup`'s job; this script shows nothing itself. (niri also copies its screenshots to
the clipboard and may show a notification of its own.)

`ocr` takes a selection the same way and runs `tesseract -l eng` on it. If it finds text, the
text goes to the clipboard; if not, the image does. Then it shows a notification through
`dunstify`, with the screenshot as the notification's image and the text (or "Couldn't find any
text.") as its body.

## Dependencies

| Program or module | Used by | For | Package (Arch / Fedora / Debian, Ubuntu) |
|---|---|---|---|
| niri | both | taking screenshots; the window rule | `niri` / `niri` / build it from source |
| Python 3, standard library | `screenshot` | | `python` / `python3` / `python3` |
| `wl-copy` | `screenshot` | the clipboard | `wl-clipboard` |
| `tesseract` with English data | `screenshot ocr` | OCR | `tesseract tesseract-data-eng` / `tesseract tesseract-langpack-eng` / `tesseract-ocr tesseract-ocr-eng` |
| `dunstify` | `screenshot ocr` | the notification | `dunst` |
| `/usr/bin/python3` with PyGObject (`gi`) | `screenshot-popup` | | `python-gobject` / `python3-gobject` / `python3-gi` |
| GTK 4 and GdkPixbuf, with their introspection data | `screenshot-popup` | the window | `gtk4` / `gtk4` / `gir1.2-gtk-4.0` |
| `xdg-open` | `screenshot-popup` | click to open | `xdg-utils` |

`screenshot-popup` starts with `#!/usr/bin/python3 -I`: the system Python, in isolated mode. It
ignores `PYTHONPATH` and your user site-packages, so PyGObject has to come from your
distribution's packages, not from `pip install --user` or a virtual environment.

`tesseract` and `dunst` are only needed for `ocr`.

## Install

```sh
mkdir -p ~/.local/bin ~/Pictures/Screenshots
install -m 755 screenshot screenshot-popup ~/.local/bin/
```

Then add the niri configuration below, and start the daemon once by hand (niri only runs
`spawn-at-startup` when it starts):

```sh
~/.local/bin/screenshot-popup &
```

## niri configuration

Everything is in [`niri/screenshot.kdl`](niri/screenshot.kdl), with comments. Copy the parts
into your `~/.config/niri/config.kdl`; the key bindings go inside your `binds { }` block.

The window rule is the part that matters. GTK uses the application id as the Wayland app-id, so
the rule matches `dev.local.ScreenshotPopup`:

```kdl
window-rule {
    match app-id=r#"^dev\.local\.ScreenshotPopup$"#
    open-floating true
    open-focused false
    default-floating-position x=16 y=16 relative-to="bottom-right"
    border { off; }
    shadow { on; }
}
```

Without it the thumbnail opens as a normal tiled window and takes the focus. With it, the
thumbnail floats over the tiled windows, and the terminal on the right keeps the focus:

![The thumbnail floating in the bottom-right corner over two tiled terminals](img/desktop.png)

Start the daemon with niri:

```kdl
spawn-at-startup "~/.local/bin/screenshot-popup"
```

Set `prefer-no-csd` as well, or GTK draws its own title bar, with minimize, maximize and close
buttons, on top of the thumbnail. It applies to every app.

The key bindings I use:

| Key | Runs |
|---|---|
| `Print`, `Ctrl+Print`, `Alt+Print` | niri's own `screenshot`, `screenshot-screen`, `screenshot-window` |
| `Mod+Shift+S` | `screenshot select` |
| `Mod+Ctrl+S` | `screenshot full` |
| `Mod+Ctrl+Shift+S` | `screenshot window` |
| `Mod+Shift+O` | `screenshot ocr` |

Both scripts use `~/Pictures/Screenshots`, which is also niri's default `screenshot-path`
folder. If your `screenshot-path` points somewhere else, change the folder in both scripts too.
The file name does not matter; the snippet sets mine (`%Y-%m-%d_%H.%M.%S.png`).

## Settings

They are constants at the top of the files.

`screenshot-popup`:

| Constant | Default | What it is |
|---|---|---|
| `WATCH_DIR` | `~/Pictures/Screenshots` | the folder it watches |
| `THUMB_WIDTH` | `260` | width of the thumbnail, in pixels |
| `THUMB_MAX_H` | `220` | maximum height; a taller picture is cropped to fill it |
| `DRAG_ICON_WIDTH` | `160` | width of the picture that follows the pointer while dragging |
| `TIMEOUT` | `8` | seconds before it closes by itself |
| `IMAGE_EXT` | `.png .jpg .jpeg .webp` | which files count as screenshots |
| `CSS` | Gruvbox colours | the frame, border and hint text |

`screenshot`:

| Constant | Default | What it is |
|---|---|---|
| `APP_NAME` | `"Screenshot"` | the application name of the OCR notification |

Its folder is not a constant: it is built from `$HOME` as `~/Pictures/Screenshots` at the start
of the `Screenshot` class. The OCR language (`eng`) is in `_process_ocr`.

## How it works

The two scripts never talk to each other. The folder is the only link between them.

`screenshot` lists the folder with the modification time of each file, asks niri for the
screenshot, and then compares the listing every half second, for up to 30 seconds. At the first
difference it takes the newest file in the folder as the screenshot, and copies it.

`screenshot-popup` is a `Gtk.Application` with the id `dev.local.ScreenshotPopup`. It keeps
itself running with no window open and watches the folder with a `Gio` file monitor. A file
counts when the monitor reports that it is finished being written, or that it was moved or
renamed into the folder, and its name ends in one of `IMAGE_EXT` and does not start with a dot.
The popup waits 150 ms, so that the file is fully written, and then opens the window. Because it
is a `Gtk.Application`, only one runs per session: a second `screenshot-popup FILE` sends its
file to the first over D-Bus and exits.

The thumbnail offers the drag in two forms at once, a file list (`text/uri-list`) and the image
itself, and the app you drop on picks the one it understands.

## Limits, stated plainly

- **niri only.** `screenshot` calls `niri msg`, and the placement of the thumbnail is a niri
  window rule. Nothing else was tried.
- **The folder is fixed** in both scripts, as described above.
- **`screenshot` takes the newest file after any change in the folder.** If something else
  saves or deletes a file there in the same moment, it can pick the wrong one.
- **If no screenshot arrives within 30 seconds**, for example because you pressed Escape in
  niri's selection, `screenshot` ends with a Python error and copies nothing. A screenshot taken
  some other way during those 30 seconds is picked up instead.
- **OCR reads English only** (`tesseract -l eng`).
- **The thumbnail closes when a drag ends**, whether or not the drop was accepted.
- **One thumbnail at a time.** Two screenshots in a row leave only the second on screen.

## What was tested

On one machine: Fedora 44 (aarch64), niri 26.04, Python 3.14, GTK 4.22, PyGObject 3.56,
wl-clipboard 2.2.1. These tests ran in a private headless session (niri nested inside
`weston --backend=headless`, with a throwaway home folder), using `niri/screenshot.kdl` from
this repository unchanged:

- A new picture in the folder opens the thumbnail in the bottom-right corner, without taking
  the focus; it closes itself after 8 seconds; the next picture opens a new one.
- `screenshot-popup FILE` with the daemon running: the file is shown by the running daemon,
  and no second process stays.
- `screenshot full` and `screenshot window`: niri saved the file, the script found it, the
  clipboard held `image/png`, and the thumbnail appeared.

Not tested in that session, because it has no pointer and no keyboard: `select` and `ocr` (they
need niri's interactive selection), dragging, clicking, and the pointer keeping the thumbnail
open. `tesseract` was not installed on the test machine. Not tested at all: other
distributions, other compositors, more than one monitor.

## About these screenshots

They come from `demo/capture.sh`. It starts the private session described above, with its own
D-Bus bus, so it does not touch your desktop or a `screenshot-popup` you already have running.
The "screenshots" it shows are pictures generated with ImageMagick, and the terminals print
made-up text. The frames are taken with `weston-screenshooter`.

## Licence

MIT. See [LICENSE](LICENSE).
