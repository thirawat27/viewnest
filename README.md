# viewnest

Apps for [QBNex](https://github.com/thirawat27/QBNex) whose screen is a web page and whose logic
is BASIC: buttons, inputs, choices, lists, tables, progress bars and messages that update live in
the browser. Written entirely in QBNex BASIC on top of
[webnest](https://github.com/thirawat27/webnest): no native library, the same on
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
| [dashboard](examples/dashboard.bas) | a side bar and pages with addresses, charts, a table that sorts, searches and is edited, a form in a window, a chat with a name for every visitor; with [dataframe](https://github.com/thirawat27/dataframe), [codemark](https://github.com/thirawat27/codemark) and [siamtext](https://github.com/thirawat27/siamtext) (`qbit install siamtext`) |
| [controls](examples/controls.bas) | the other widgets: numbers, tags, stars, ranges, tabs, a tree, files, code, Markdown |

```sh
qb run examples/todo.bas
```

## How it works

1. The browser asks for `/`: the loop runs once and its widgets make the page. The page then opens
   a WebSocket to the program (`/_vn/ws`).
2. A click, a change or Enter in the page is sent to the program over the WebSocket.
3. The loop runs once with that event (`ViewButton` gives -1, `ViewInput` the new text, ...), then
   once more to draw the page as it is after the change. That page, and every other page that is
   open, is sent the bytes of the HTML that are different from what it shows.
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
| `s$ = ViewInput("Name", s$, [kind$])` | `kind$`: `text`, `password`, `number`, `email`, `date`, `time`, `datetime-local`, `month`, `week`, `search`, `tel`, `url`, `color` |
| `v# = ViewNumber("Guests", v#, 1, 12)` | only a number between the two comes back |
| `s$ = ViewTextArea("Notes", s$, [rows])` | several lines |
| `ok = ViewCheck("Agree", ok)`, `ViewSwitch` | -1 or 0 |
| `n = ViewSelect("City", "Bangkok\|Phuket", n)` | a list that opens; 1 is the first choice, 0 none |
| `n = ViewRadio("Size", "S\|M\|L", n)` | all choices shown |
| `s$ = ViewMulti("On", "Coffee\|Tea\|Cocoa", s$)` | any number of choices: `"1,3"` |
| `s$ = ViewTags("Tags", s$)` | words: `"red\|blue"` |
| `n = ViewRating("Stars", n)`, `s$ = ViewRange("Price", s$, 0, 500)` | 1 to 5 stars; two handles: `"20,80"` |
| `v# = ViewSlider("Volume", v#, 0, 100, [step])` | a handle to drag |
| `row = ViewTable("Item\|Price>", cells$(), rows, row)` | `cells$(row, column)`; a click chooses a row. `>` puts a column on the right |
| `row = ViewTable(..., row, "sort\|search\|pages:20\|edit:2\|buttons:Delete")` | a table that sorts, searches, turns pages and is edited; `ViewTableAction` and `ViewTableRow` say what was done |
| `i = ViewList(items$(), count, i)` | a click chooses an item; 1 is the first |
| `n = ViewTree(items$(), count, n)`, `n = ViewTabs("One\|Two", n)`, `n = ViewPager(n, pages)` | a tree (two spaces for each level), tabs, page buttons |
| `IF ViewUpload("Photo", "image/*") THEN` | a file has come: `ViewFileName`, `ViewFileData` |
| `IF ViewConfirm("Clear", "Really?") THEN`, `IF ViewKey("Ctrl+S") THEN` | a button that asks first; keys |
| `new$ = ViewChat("Message", who$(), said$(), count, me$)` | a chat; the message that was sent |
| `ViewProgress fraction, [text$]` | 0 to 1; below 0 for busy |

`ViewChanged` is -1 when the widget just drawn was changed in this turn, and `ViewEntered` when
Enter was pressed in the `ViewInput` just drawn. Two widgets with the same caption need a name:
`ViewId "delete" + STR$(i)`.

What is said before a widget is about it: `ViewHint`, `ViewError`, `ViewPlaceholder`,
`ViewSuggest`, `ViewRequired`, `ViewDisable`. In a form the values come together, with its button:

```basic
ViewForm
IF tried AND INSTR(mail$, "@") = 0 THEN ViewError "Not an e-mail address"
mail$ = ViewInput("E-mail", mail$, "email")
IF ViewSubmit("Save") THEN tried = -1
ViewEnd
```

## Text and messages

`ViewHeading text$, [level]`, `ViewText`, `ViewNote` (small and grey), `ViewLink text$, url$`,
`ViewAlert text$, [kind$]` (a box on the page), `ViewToast text$, [kind$]` (a message in the corner
for three seconds), `ViewDivider`, and `ViewHtml html$` for HTML of your own. `kind$` is `info`,
`ok`, `warn` or `error`. Text is escaped for you, and it is UTF-8, so Thai works as it is.

`ViewBadge`, `ViewMetric`, `ViewSteps`, `ViewAvatar`, `ViewImage`, `ViewVideo`, `ViewAudio`,
`ViewCode`, `ViewMarkdown`, `ViewCopy`, `ViewDownload`, `ViewSpinner` and `ViewSkeleton` show what
their names say. Charts are drawn by the module (`line`, `area`, `bar`, `pie`):

```basic
DIM sales(1 TO 3) AS DOUBLE
sales(1) = 120: sales(2) = 180: sales(3) = 150
ViewChartData "Sales", sales()
ViewChart "bar", "Sales by month", "Jan|Feb|Mar"
```

## Tables, charts, QR codes and barcodes of other packages

`'$IMPORT:'viewnest_frames'` instead of `viewnest` puts frames of
[dataframe](https://github.com/thirawat27/dataframe) on the page, `viewnest_codes` QR codes and
barcodes of [codemark](https://github.com/thirawat27/codemark), and `viewnest_extra` is both
(`qbit install viewnest` brings them all). Import only what the program uses: it compiles faster.

```basic
'$IMPORT:'viewnest_extra'
$CONSOLE:ONLY
sales = DF_ParseCSV("Month,Sales" + CHR$(10) + "Jan,120" + CHR$(10) + "Feb,180")
ViewApp "Sales"
DO WHILE ViewOpen
    row = ViewFrame(sales, row, "sort|edit:2")
    ViewChartFrame "bar", "Sales by month", sales, "Month", "Sales"
    ViewQr ViewUrl, "The address of this page"
    ViewBarcode Ean13Bars("885000000001"), "8850000000010"
LOOP
```

## Layout

```basic
ViewCard "Details"      ' a card with a title, until ViewEnd
ViewRow                 ' side by side, until ViewEnd
ViewColumn              ' a column inside a row, until ViewEnd
ViewEnd
ViewEnd
ViewGrid 3              ' cells of the same width, until ViewEnd
ViewEnd
ViewDetails "More"      ' a part that opens and closes, until ViewEnd
ViewEnd
```

What is left open at the end of a turn is closed for you. `ViewSidebar` is a bar at the side of the
page, and `ViewModal` a window over it:

```basic
edit = ViewModal("Edit", edit) ' 0 after the visitor closed it
IF edit THEN
    s$ = ViewInput("Name", s$)
    ViewEnd
END IF
```

## Pages and visitors

```basic
ViewApp "Shop"
ViewAddPage "/", "Home"
ViewAddPage "/orders", "Orders"
ViewAddPage "/orders/:id"
DO WHILE ViewOpen
    ViewNav ' links to the pages that have a title
    IF ViewPage("/orders") THEN ViewLink "Order 7", "/orders/7"
    IF ViewPage("/orders/:id") THEN ViewText "Order " + ViewParam("id")
    ' plain variables are the same for everybody; this name is one visitor's
    me$ = ViewInput("Your name", ViewGet("name", "Guest"))
    ViewSet "name", me$
LOOP
```

## The app

| | |
|---|---|
| `ViewApp title$, [port], [openBrowser]` | port 8080 by default; `openBrowser` 0 or `VIEWNEST_NO_BROWSER=1` only prints the address |
| `DO WHILE ViewOpen` ... `LOOP` | one turn for every page, event and other request, until `ViewStop` |
| `ViewPoll` | the same but never waits, for a loop that does something else too |
| `ViewTitle`, `ViewTheme "dark"`, `ViewWidth pixels` | the tab title, the theme (`auto` follows the visitor's computer), the widest the page gets |
| `ViewColor "accent", "#0f766e"`, `ViewLanguage "th"` | the colours of the theme; the language of the page's own words |
| `ViewCss css$`, `ViewScript js$`, `ViewEvent(name$)` | rules, a script and elements of your own, and what they send |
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

The view uses `/`, the addresses of `ViewAddPage`, and those that begin with `/_vn/`. Every other request, and every event of a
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
  variables. A change made in one tab shows in the others at once. What belongs to one visitor is
  kept with `ViewSet`, in memory and until the program ends. A toast goes only to the tab
  whose click made it (or to all of them, from `ViewRefresh` and `ViewUpdate` turns).
- A click runs the loop twice: once to take it, once to draw. Code that should run once per click
  belongs inside `IF ViewButton(...) THEN`.
- What a visitor types, uploads or edits in a table can be anything: `accept`, `ViewRequired` and the
  kind of a `ViewInput` only help in the browser. Look at a value before you use it.
- The WebSocket, `POST /_vn/event` and `POST /_vn/upload` take only pages of the program's own address (the `Origin` must
  be the `Host`), so another web site open in the browser cannot drive the app. A proxy in front has
  to pass the `Host` on (`proxy_set_header Host $http_host;` in nginx).
- viewnest listens on every address of the computer, as webnest does. For use beyond your own
  network, put it behind a proxy with HTTPS and a login.

- webnest serves 64 connections at once, and every open page keeps one. Rows and items above 32,767
  are shown but cannot be chosen.

[docs/reference.md](docs/reference.md) has every statement and function.

## Tests

`tests/cases` holds programs that start a view and talk to it over real connections, the way the
page does: HTTP, and WebSockets with the `ws` client of QBNex (2.4.1 or later; `socket.bas`). `frames.bas` needs
[qbtest](https://github.com/thirawat27/qbtest) too (`qbit install qbtest`). CI
runs them with the QBNex conformance runner on Windows, Linux and macOS.

## Changes

[CHANGELOG.md](CHANGELOG.md) says what changed in every version.

## License

MIT
