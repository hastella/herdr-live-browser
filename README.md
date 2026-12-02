# herdr-live-browser

A real Chromium inside a [Herdr](https://herdr.dev) pane, on Windows. Open your dev server beside the agent working on it, as a desktop page, a phone, or both side by side, and watch every change land. Click, scroll and type in it as in any browser, and let your agents drive the same page.

![live-browser](preview.png)

Inspired by [terminal-browser](https://github.com/zenbu-labs/terminal-browser), which runs on macOS and Linux (Windows only through WSL). This one runs natively on Windows: headless Chrome or Edge renders the page, and its frames are drawn into the Herdr terminal with the Kitty graphics protocol.

## Install

Needs Windows, [Herdr](https://herdr.dev), Node.js 20 or later, and Chrome or Edge.

```powershell
irm https://raw.githubusercontent.com/hastella/herdr-live-browser/main/install.ps1 | iex
```

This copies `mods/live-browser` to `~/.config/herdr-app/mods/`, puts a `live-browser` command in `%LOCALAPPDATA%\herdr-live-browser\bin` (added to your user PATH), and runs `herdr-app check` on the mod. Open a new terminal afterwards. Run `live-browser upgrade` to update.

Optional, in the layout you use:

```powershell
live-browser setup            # Ctrl+click a localhost URL in any terminal to open it here
live-browser setup --column   # also a browser column on the right of the window
```

`setup` edits the shown layout and keeps a copy beside it (`<layout>.json.before-live-browser`).

## Usage

```text
live-browser                     open the browser (a list of local dev servers)
live-browser open <url>          open a URL (starts the browser if needed)
    --split=right|down             where a new browser goes (default: the browser
                                   column if the layout has one, else a split right)
    --tab                          in a new tab instead
    --mode=fit|web|mobile|both     how the page is shown
live-browser ls                  the running browser: pid, URL, mode, CDP
live-browser close               close it
live-browser setup [--column]    Ctrl+click on localhost links, optionally a column
live-browser action <command>    drive the page (for agents)
live-browser upgrade
```

There is one browser at a time. `open` while it runs sends the URL to it.

### In the browser

| | |
| --- | --- |
| **☰ Local** | the dev servers answering on the usual ports (5173, 3000, 8080, …) |
| **◀ ▶ ⟳** | back, forward, reload |
| URL | click it or press Ctrl+L, type, Enter. Text that isn't a URL is searched |
| **Fit** | the page laid out at the pane's width, text at terminal size |
| **Web** | a 1280px desktop, scaled to fit |
| **Mobile** | a 390×844 phone (iPhone user agent, touch) |
| **Both** | a 16:10 desktop window and a phone, framed side by side |
| Ctrl+R | reload |

Mouse clicks, drags, the wheel and the keyboard go to the page.

### For agents

`live-browser action` works on the page you are looking at, so you see what the agent does and can step in:

```text
snapshot                 visible text and interactive elements as @e1, @e2, ...
click <@ref|selector>    real mouse events
fill <@ref|selector> <text>
type <text>  |  press <key>  |  hover <@ref|selector>  |  scroll <up|down> [px]
goto <url>  |  back  |  forward  |  reload
get <url|title|text> [selector]  |  eval <javascript>
screenshot [file.png]  |  wait <ms|selector>
```

```text
$ live-browser action snapshot
# Storefront · Checkout
http://localhost:5180/checkout

## Interactive
@e4 text input "holly@north" value="holly@north"
@e8 button "Place order · $86.00"
...
$ live-browser action fill @e4 holly@northpole.com
$ live-browser action click @e8
```

The browser is also on the Chrome DevTools Protocol at `http://127.0.0.1:9333`, so Playwright (`chromium.connectOverCDP("http://127.0.0.1:9333")`), Browser Use or any CDP client can drive it.

## What it touches

- Starts Chrome or Edge headless with its own profile in `%LOCALAPPDATA%\herdr-live-browser\profile`, listening for CDP on 127.0.0.1:9333 (`--port=` to change it).
- Runs `hc` and `herdr-app` to open its pane and, with a browser column, to point the column at it.
- Every 5s the column's list asks the usual localhost ports for their page title.
- Sets the console's input mode while it runs, so mouse reports reach it (Windows only sends them as escape sequences with `ENABLE_VIRTUAL_TERMINAL_INPUT`).
- `setup` edits the shown layout file (with a backup). Nothing else outside its own folders.

## Uninstall

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/hastella/herdr-live-browser/main/install.ps1))) -Uninstall
```

## Limits

- Frames are PNGs over CDP, so the picture is a little softer than a real window, and very fast animation can drop frames.
- Switching mode reopens the page (form input is lost).
- Herdr on Windows is the tested terminal. Other terminals need Kitty graphics, SGR mouse and `CSI 14t` / `CSI 18t` replies.

See [RECIPE.md](RECIPE.md) for how it's built. MIT license.
