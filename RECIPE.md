# Live Browser

A real Chromium in a Herdr terminal pane on Windows: the page your dev server
serves, beside the agent changing it, as a desktop page, a phone, or both. You
click, scroll and type in it; agents drive the same page with
`live-browser action` or over CDP.

![Live Browser](preview.png)

## What you see

It has no colors of its own: every style below is an SGR code from
`look.js`, overridable in `<state>/config.json` (`live-browser config`), and
the defaults use only the terminal's foreground, bold, dim, underline,
reverse and ANSI red/yellow/green, so the pane follows any Herdr theme.

- **The pane** (a terminal running `browser.js`):
  - Row 1, the bar: `☰ Local` (bold), `◀`, `▶`, `⟳` (bold, two spaces each
    side), a space, the URL filling the room left (or "Local dev servers" on
    the list page; while editing, underlined with a `▏` caret), then
    ` Fit  Web  Mobile  Both `. The current mode is reverse video and bold,
    the others dim.
  - The page, as a Kitty graphics image covering rows 2 to the last but one.
    Web: a caption row (three dots in ANSI red, yellow, green and
    "Desktop · 1280px") over the page. Mobile and Both draw outlines in box
    characters (dim): the phone's `╭─ iPhone · 390×844 ─╮` with a
    bold `━━━━━━` home bar in its bottom border; in Both, the desktop as a
    16:10 window (`╭─ ●●● Desktop · 1280px ─╮`) left of the phone, 2 cells
    apart. The phone takes the width its height allows, at most 42%. Each
    device is centered in the pane's height.
  - Last row, dim: `CDP http://127.0.0.1:9333 · click to focus, scroll, type`,
    or an error after the `·`.
- **The list page** (`☰ Local`, or `live-browser` with no URL): a `data:`
  page, "Local dev servers", a white card per server that answers (bold
  host:port, gray title), or a hint when none does.
- **The column** (`live-browser setup --column`, optional): a `chrome`
  column of 560px (360 to 1100) on the right of the root row, holding a stack
  `browser-stack`. Its `browser-launcher` child is the `live-browser` mod
  view: "Browser" (11.5px, dim), one line of help, a card per dev server
  (terminal icon in `accent`, URL, page title), "Back to browser" while one
  runs, else "Open browser", a spinner while starting, errors in `blocked`.

## How it behaves

- **Opening** (`launch.js`): a running browser (pid in `cdp.json` alive) gets
  the URL and mode through `open.txt` (`url\nstamp\nmode`), which it polls
  every 400ms. Otherwise a new one starts: in the shown layout's
  `browser-stack` if it has one (`hc run --bg --name live-browser
  --outlive-parent`, without `HC_TERMINAL_ID` so it's nobody's child, then the
  stack gets a `browser-slot` terminal block and `layout.select` shows it),
  else `pane.split {direction: "right", argv}`, or `--split=down`, or
  `--tab` (`tab.new`).
- **Ctrl+click** on `http(s)://localhost|127.0.0.1|0.0.0.0|[::1]` in any
  terminal goes to `link.js`, which runs `launch.js` with the URL.
- **Rendering:** headless Chrome or Edge (`--headless=new
  --remote-debugging-port=9333`, its own `--user-data-dir`). One CDP
  WebSocket with flat sessions; per view `Target.createTarget {newWindow:
  true}` (a background tab of one window stops painting), attach,
  `Emulation.setDeviceMetricsOverride`, `Page.startScreencast {format: "png"}`
  acked frame by frame. Each frame is sent as `ESC_Ga=T,f=100,t=d` in 4096-byte
  chunks with `c`/`r` set to the view's cells, alternating two image ids per
  view and deleting the other one, so there's no flicker.
- **Sizes:** the pane's pixels (`CSI 14t`) and cells (`CSI 18t`) are asked at
  start and every 1.5s; when either changes, the views are laid out again.
  **Fit**: device scale = cell height / 25, clamped 1 to 3 (`--scale=`
  overrides), CSS size = view pixels / scale. **Web**: 1280 CSS px wide,
  scaled to the view. **Mobile**: 390x844, iPhone user agent, touch
  emulation. **Both**: Web (1280x800 CSS) and Mobile, two targets.
- **Input:** SGR mouse (`?1000h ?1002h ?1006h`). Row 1 clicks hit the bar's
  regions; elsewhere the cell center maps to the view's CSS px and goes out as
  `Input.dispatchMouseEvent` (press, release, drag as moved with buttons,
  wheel ±120). Keys: Enter, Backspace, Tab, arrows, Home, End, Delete,
  PageUp/Down, Escape as key events; printable text as `Input.insertText`;
  Ctrl+L edits the URL; Ctrl+R reloads; other Ctrl+letters go to the page
  with the Ctrl modifier. A URL without a scheme gets `http://` for local
  hosts, `https://` for domains; anything else is a Google search.
- **Leaving:** Chrome is killed and `cdp.json` removed; a column browser also
  runs `launch.js --unbind`, so the column shows its list again.
- **`live-browser action`:** connects to the main view's page target (from
  `cdp.json`) with its own WebSocket. `snapshot` marks visible interactive
  elements `data-lb-ref="eN"` and prints them with the page's text; clicks
  scroll the element into view and dispatch real mouse events at its center.

## Built from

- `mods/live-browser/` (`"place": "none"`, a `link_handlers` entry for the
  local URL pattern): `browser.js`, `launch.js`, `cli.js` (the command),
  `main.js` (the column view; `exec`, `hc`, `theme`, `appHome`, `checking`),
  `link.js` (`handleLink`), `detect.js` (probes 5173, 5174, 3000, 3001, 4200,
  4321, 5000, 8000, 8080, 8081, 19006 for a `<title>`), `package.json`.
- `look.js`: the default styles (`button`, `nav`, `url`, `editing`, `mode`,
  `modeActive`, `status`, `frame`, `label`, `dots`, `homeBar`) and
  `frames: true`, `colorScheme: "page"`. `browser.js` rereads
  `config.json` when its mtime changes (every 400ms) and redraws; with
  `frames: false` the views sit edge to edge, top-aligned; `colorScheme`
  light/dark goes to `Emulation.setEmulatedMedia`.
- The list page asks the terminal's colors (`OSC 10;?`, `OSC 11;?`) and uses
  them, light gray and white when there's no answer. Other OSC replies are
  dropped, never typed into the page.
- Under 72 columns the bar is compact: `☰`, `⟳` with one space each side,
  `Fit Web Mob Both`.
- `install.ps1`: copies the mod, writes `live-browser.cmd` into
  `%LOCALAPPDATA%\herdr-live-browser\bin`, adds it to the user PATH, runs
  `herdr-app check`.
- `live-browser setup`: root `"link_handlers": [..., "live-browser"]` in the
  shown layout; `--column` appends the column above to the root row.

## Watch out

- On Windows, Node's raw mode reads console key records only: mouse reports
  never arrive until the console input has `ENABLE_VIRTUAL_TERMINAL_INPUT`
  (0x200) and loses `QUICK_EDIT` (0x40) and `MOUSE_INPUT` (0x10). Node can't
  set it; a PowerShell child that shares the console calls `SetConsoleMode`.
- Node's `columns`/`rows` can keep the size the terminal started with after
  Herdr moves it into a block; trust `CSI 18t`.
- Herdr drops a terminal block from a layout when its terminal ends, so the
  column keeps the browser in a stack beside its list.
- `hc run` starts programs with the core's environment: pass options as
  arguments, not environment variables.
- A Chrome killed along with its terminal can stay on the port. Close it with
  `Browser.close` on its `/json/version` socket before starting a new one.
- The pixel size reply can arrive before Chrome is up: lay out only once CDP
  is connected.
- Node 20 needs `--experimental-websocket` for `WebSocket`.
- Selecting a stack child right after writing the layout file does nothing:
  Herdr hasn't read the file yet. Wait ~600ms, select, and again ~900ms later.
- A browser that exits unbinds only the slot showing its own terminal
  (`--unbind --only=<terminal>`), or it hides a newer browser.

## Done when

- `live-browser open http://localhost:5173` shows the page in a pane split
  right, and it follows the dev server's reloads.
- Clicks, the wheel and typing work in the page; Ctrl+L goes to a typed URL.
- Fit, Web, Mobile and Both switch; Both shows desktop and phone side by side.
- `☰ Local` lists the dev servers and opens one.
- `live-browser action snapshot`, `fill`, `click` act on the page you see.
- With `setup --column`, the column lists servers, shows the browser, and
  Ctrl+click on a localhost URL opens it there.
- `herdr-app check` passes for `mods/live-browser`.
