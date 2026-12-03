# herdr-live-browser

A real Chromium inside a [Herdr](https://herdr.dev) pane, on Windows. Open your dev server beside the agent working on it, as a desktop page, a phone, or both side by side, and watch every change land. Click, scroll and type in it as in any browser, and let your agents drive the same page.

![live-browser](preview.png)

Inspired by [terminal-browser](https://github.com/zenbu-labs/terminal-browser), which runs on macOS and Linux (Windows only through WSL). This one runs natively on Windows: headless Chrome or Edge renders the page, and its frames are drawn into the Herdr terminal with the Kitty graphics protocol.

**Just the feature, no theme of its own.** live-browser doesn't ship a layout or a theme and doesn't change yours. It's a pane (or a column, if you want one) that takes on whatever Herdr theme you use, light or dark. The bar and device frames use your terminal's own foreground, dim, bold and ANSI colors, and you can restyle every part (see [Look](#look)). The preview above is Herdr's default layout and theme.

## When to use it

live-browser is for **watching and lightly using** a page next to the agents working on it:

- seeing every change an agent makes land, without leaving Herdr
- checking a layout as a desktop page and a phone at the same time
- clicking through a flow, filling a short form, checking a fix
- watching an agent drive the page (`live-browser action`, or Playwright over CDP) and stepping in

For long sessions in the page, such as logging in to many accounts, long forms, debugging with DevTools, video or heavy animation, use a real Chrome window beside Herdr. Agents can keep driving the same browser over CDP (`http://127.0.0.1:9333`) while you do.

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
live-browser config              how the bar and frames look; config set, config reset
live-browser upgrade
```

There is one browser at a time. `open` while it runs sends the URL to it.

### In the browser

| | |
| --- | --- |
| **☰ Local** | the dev servers answering on the usual ports (5173, 3000, 8080, …) |
| **◀ ▶ ⟳** | back, forward, reload |
| URL | click it or press Ctrl+L: the address shows selected, so typing replaces it; the arrows, Home, End or a click put the caret where you want to edit. Enter goes; text that isn't a URL is searched. Click away and back and what you typed is still there |
| **Fit** | the page laid out at the pane's width, text at terminal size |
| **Web** | a 1280px desktop, scaled to fit |
| **Mobile** | a 390×844 phone (iPhone user agent, touch) |
| **Both** | a 16:10 desktop window and a phone, framed side by side; in a pane taller than it is wide (a column), the desktop over the phone |
| Ctrl+R | reload |

Mouse clicks, drags, the wheel and the keyboard go to the page. Korean (and other IME) input works in the page and the URL bar: jamo are joined into syllables and shown as a composition while you type, and wide characters take two cells. On narrow panes the bar shortens its labels (`☰`, `Mob`) so it never wraps.

### Look

By default live-browser has no colors of its own: it follows your Herdr theme. Change any part with `live-browser config set`. A running browser picks the change up within a second.

```powershell
live-browser config                                  # every setting, shown in its own style
live-browser config set theme.frame "38;5;244"       # device outlines in a 256-color gray
live-browser config set theme.modeActive "1;38;2;82;112;143"   # the current mode in your accent color
live-browser config set theme.dots "2 2 2"           # quiet window dots
live-browser config set frames off                   # no device frames: plain views, edge to edge
live-browser config set colorScheme dark             # pages see prefers-color-scheme: dark
live-browser config reset                            # back to the defaults
```

| Key | Default | What |
| --- | --- | --- |
| `frames` | `on` | device outlines in Web, Mobile and Both |
| `colorScheme` | `page` | `page` leaves pages alone; `light` / `dark` sets what they see as `prefers-color-scheme` |
| `theme.button` | `1` (bold) | ☰ Local and ⟳ |
| `theme.nav` | plain | ◀ ▶ |
| `theme.url` / `theme.editing` | plain / `4` (underline) | the URL, and while you type it |
| `theme.mode` / `theme.modeActive` | `2` (dim) / `7;1` (reverse, bold) | Fit Web Mobile Both |
| `theme.status` | `2` | the last row |
| `theme.frame` / `theme.label` | `2` / plain | outlines, and their labels |
| `theme.dots` | `31 33 32` | the window's three dots, in your theme's red, yellow, green |
| `theme.homeBar` | `1` | the phone's home bar |

Values are [SGR codes](https://en.wikipedia.org/wiki/ANSI_escape_code#SGR): `1` bold, `2` dim, `4` underline, `7` reverse, `31`–`37` your theme's ANSI colors, `38;5;N` a 256-color, `38;2;R;G;B` an exact color. They're saved in `%LOCALAPPDATA%\herdr-live-browser\config.json`, which you can also edit by hand:

```json
{ "frames": true, "colorScheme": "page", "theme": { "frame": "38;5;244", "dots": ["2", "2", "2"] } }
```

The local dev-server list page uses your terminal's foreground and background colors when the terminal reports them.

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
- `setup` edits the shown layout file (with a backup). `config` writes `%LOCALAPPDATA%\herdr-live-browser\config.json`. Nothing else outside its own folders; no theme, no keys, no layout of yours is changed otherwise.

## Uninstall

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/hastella/herdr-live-browser/main/install.ps1))) -Uninstall
```

## Limits

The page is drawn from frames, not shown in a real window, so anything a browser window does for itself has to be rebuilt here, and some of it isn't:

- **Picture:** frames are PNGs over CDP, so the picture is a little softer than a real window. Very fast animation and video drop frames, and a busy page costs more CPU than a normal tab.
- **Latency:** a click or a key reaches the page and comes back as a new frame, so it lags a real window slightly.
- **No browser UI:** no DevTools, tabs, downloads bar, file picker, print dialog, `alert`/`confirm` boxes, password manager or extensions. When you need DevTools, open `chrome://inspect` in your own Chrome, add `localhost:9333` under Configure, and inspect the page from there.
- **Input:** clicks, drags, the wheel, keys, Korean and other IME input work, and pasting text arrives as typed text. Copying out of the page may not reach the system clipboard, and dragging files in and the browser's own right-click menu don't work.
- **Mode switch:** switching Fit / Web / Mobile / Both reopens a view, so text typed in the page is lost. Resizing or refocusing the pane doesn't reload it.
- **One browser at a time,** shared by every Herdr window on the machine.
- **Terminal:** Herdr on Windows is the tested terminal. Others need Kitty graphics, SGR mouse and `CSI 14t` / `CSI 18t` replies.

See [RECIPE.md](RECIPE.md) for how it's built. MIT license.
