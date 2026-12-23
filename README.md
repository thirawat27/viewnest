# viewnest

Apps for [QBNex](https://github.com/thirawat27/QBNex) whose screen is a web page and whose logic
is BASIC: buttons, inputs, choices, lists, tables, progress bars and messages that update live in
the browser. Written entirely in QBNex BASIC on top of
[webnest](https://github.com/thirawat27/webnest): one file, no native library, the same on
Windows, Linux and macOS.

[ภาษาไทย](README.th.md)

```basic
'$IMPORT:'viewnest'
$CONSOLE:ONLY

ViewApp "Hello"
DO WHILE ViewOpen
    ViewHeading "Hello from QBNex", 1
    who$ = ViewInput("Your name", who$)
    IF ViewButton("Greet", "primary") THEN ViewToast "Hello, " + who$ + "!", "ok"
LOOP
SYSTEM
```

That is a whole app: `ViewApp` starts a web server and opens the browser. The loop says what is on
the page, the way a [formkit](https://github.com/thirawat27/formkit) loop says what is in a
window, and a widget gives back its value, changed or not. There is no HTML, JavaScript or event
handler to write, and the page looks good without any CSS of your own (with a dark theme too).

## Install

```sh
qbit install viewnest          # from the registry; installs webnest with it
qbit install ./viewnest        # or from a copy of this repository
```

## Showcase

<table align="center">
  <tr>
    <td width="50%" align="center"><a href="docs/images/gallery.png"><img src="docs/images/gallery.png" width="100%" alt="Every widget on one page"></a><br><b><a href="examples/gallery.bas">gallery</a></b><br>Every widget on one page</td>
    <td width="50%" align="center"><a href="docs/images/dark.png"><img src="docs/images/dark.png" width="100%" alt="The same page in the dark theme"></a><br><b><a href="examples/gallery.bas">gallery: dark</a></b><br>One tick changes the theme</td>
  </tr>
  <tr>
    <td width="50%" align="center"><a href="docs/images/todo.png"><img src="docs/images/todo.png" width="100%" alt="A to-do list"></a><br><b><a href="examples/todo.bas">todo</a></b><br>Input, a list, progress and a message</td>
    <td width="50%" align="center"><a href="docs/images/phone.png"><img src="docs/images/phone.png" width="100%" alt="The gallery on a phone"></a><br><b><a href="examples/gallery.bas">gallery: phone</a></b><br>The columns stack by themselves</td>
  </tr>
</table>

## Examples

| | |
|---|---|
| [hello](examples/hello.bas) | a text box, a button and a message |
| [todo](examples/todo.bas) | a to-do list: cards, a row, a list, a check box, a select, a progress bar |
| [gallery](examples/gallery.bas) | every widget, a dark theme switch, a table, and a clock that refreshes |
| [worker](examples/worker.bas) | a job that runs between turns, its progress pushed to every page with `ViewUpdate` |

```sh
qb run examples/todo.bas
```

## How it works

1. The browser asks for `/`: the loop runs once and its widgets make the page. The page then opens
   a WebSocket to the program (`/_vn/ws`).
2. A click, a change or Enter in the page is sent to the program over the WebSocket.
3. The loop runs once with that event (`ViewButton` gives -1, `ViewInput` the new text, ...), then
   once more to draw the page as it is after the change. The new HTML goes to that page and to every
   other page that is open.
4. The program can also draw without being asked: `ViewRefresh` every so many seconds, and
   `ViewUpdate` when it has changed something by itself.

The browser keeps the focus and the caret where they were, and what is being typed is sent when
the typing stops, so typing feels normal. Events are sent one after the other, in order. When the
socket drops (the program was restarted, the computer slept) the page shows itself greyed out and
connects again by itself. Without a WebSocket (an old browser, a proxy that does not pass it) the
page sends its events as `POST /_vn/event` and asks for `ViewRefresh` turns itself, as viewnest
0.1 did.

## Widgets

| | |
|---|---|
| `IF ViewButton("Save", [style$]) THEN` | `style$`: `"primary"`, `"danger"` or `""` |
| `s$ = ViewInput("Name", s$, [kind$])` | `kind$`: `text`, `password`, `number`, `email`, `date`, `time`, `search`, `tel`, `url`, `color` |
| `s$ = ViewTextArea("Notes", s$, [rows])` | several lines |
| `ok = ViewCheck("Agree", ok)` | -1 or 0 |
| `n = ViewSelect("City", "Bangkok\|Phuket", n)` | a list that opens; 1 is the first choice, 0 none |
| `n = ViewRadio("Size", "S\|M\|L", n)` | all choices shown |
| `v# = ViewSlider("Volume", v#, 0, 100, [step])` | a handle to drag |
| `row = ViewTable("Item\|Price>", cells$(), rows, row)` | `cells$(row, column)`; a click chooses a row. `>` puts a column on the right |
| `i = ViewList(items$(), count, i)` | a click chooses an item; 1 is the first |
| `ViewProgress fraction, [text$]` | 0 to 1; below 0 for busy |

`ViewChanged` is -1 when the widget just drawn was changed in this turn, and `ViewEntered` when
Enter was pressed in the `ViewInput` just drawn. Two widgets with the same caption need a name:
`ViewId "delete" + STR$(i)`.

## Text and messages

`ViewHeading text$, [level]`, `ViewText`, `ViewNote` (small and grey), `ViewLink text$, url$`,
`ViewAlert text$, [kind$]` (a box on the page), `ViewToast text$, [kind$]` (a message in the corner
for three seconds), `ViewDivider`, and `ViewHtml html$` for HTML of your own. `kind$` is `info`,
`ok`, `warn` or `error`. Text is escaped for you, and it is UTF-8, so Thai works as it is.

## Layout

```basic
ViewCard "Details"      ' a card with a title, until ViewEnd
ViewRow                 ' side by side, until ViewEnd
ViewColumn              ' a column inside a row, until ViewEnd
ViewEnd
```

What is left open at the end of a turn is closed for you.

## The app

| | |
|---|---|
| `ViewApp title$, [port], [openBrowser]` | port 8080 by default; `openBrowser` 0 or `VIEWNEST_NO_BROWSER=1` only prints the address |
| `DO WHILE ViewOpen` ... `LOOP` | one turn for every page, event and other request, until `ViewStop` |
| `ViewPoll` | the same but never waits, for a loop that does something else too |
| `ViewTitle`, `ViewTheme "dark"`, `ViewWidth pixels` | the tab title, the theme, the widest the page gets |
| `ViewRefresh seconds` | a new turn that often, sent to every page, for values that change by themselves |
| `ViewUpdate` | a new turn for every page as soon as the loop runs, after the program changed something itself |
| `ViewPages` | how many pages are open |
| `ViewStop`, `ViewClose`, `ViewUrl` | end after this turn, end now, the address |

`ViewUpdate` belongs in a loop with `ViewPoll`, where the program does work between turns:

```basic
DO
    IF ViewPoll THEN
        ViewProgress done / 100
    ELSEIF done < 100 THEN
        done = done + 1 ' a step of the work
        ViewUpdate
    END IF
LOOP
```

## Routes beside the view

The view uses `/`, `/_vn/ws` and `/_vn/event`. Every other request, and every event of a
WebSocket of your own (`WebSocketRoute`), runs the loop too, with `ViewTurn` 0, so the routes of
webnest work in the same loop:

```basic
DO WHILE ViewOpen
    IF NOT ViewTurn THEN
        IF Route("GET", "/api/count") THEN ReplyJson "{" + JsonPair("count", STR$(count)) + "}"
    END IF
    IF ViewButton("Add") THEN count = count + 1
    ViewText "Count:" + STR$(count)
LOOP
```

## Good to know

- Every browser tab shows the same app with the same values: there is one program and one set of
  variables. A change made in one tab shows in the others at once. A toast goes only to the tab
  whose click made it (or to all of them, from `ViewRefresh` and `ViewUpdate` turns).
- A click runs the loop twice: once to take it, once to draw. Code that should run once per click
  belongs inside `IF ViewButton(...) THEN`.
- The WebSocket and `POST /_vn/event` take only pages of the program's own address (the `Origin` must
  be the `Host`), so another web site open in the browser cannot drive the app. A proxy in front has
  to pass the `Host` on (`proxy_set_header Host $http_host;` in nginx).
- viewnest listens on every address of the computer, as webnest does. For use beyond your own
  network, put it behind a proxy with HTTPS and a login.

[docs/reference.md](docs/reference.md) has every statement and function.

## Tests

`tests/cases` holds programs that start a view and talk to it over real connections, the way the
page does: HTTP, and WebSockets with the `ws` client of QBNex (2.4.1 or later; `socket.bas`). CI
runs them with the QBNex conformance runner on Windows, Linux and macOS.

## Changes

- **0.3.0**: an event from another web site is refused (`403`): a proxy in front has to pass the
  `Host` on. `ViewUpdate` draws at most about 30 times a second, a choice that is not there is
  ignored, and rows above 32,767 are shown but cannot be chosen. Needs QBNex 2.6.2.
- **0.2.0**: the page and the program talk over a WebSocket (webnest 0.2). Every open page shows a
  change at once; `ViewRefresh` is sent by the program; `ViewUpdate` and `ViewPages` are new; the
  page connects again when the socket drops, and falls back to `POST /_vn/event` without one.
- **0.1.0**: the first release.

## License

MIT
