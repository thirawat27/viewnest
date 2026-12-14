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

## Examples

| | |
|---|---|
| [hello](examples/hello.bas) | a text box, a button and a message |
| [todo](examples/todo.bas) | a to-do list: cards, a row, a list, a check box, a select, a progress bar |
| [gallery](examples/gallery.bas) | every widget, a dark theme switch, a table, and a clock that refreshes |

```sh
qb run examples/todo.bas
```

## How it works

1. The browser asks for `/`: the loop runs once and its widgets make the page.
2. A click, a change or Enter in the page is sent to the program (`POST /_vn/event`).
3. The loop runs once with that event (`ViewButton` gives -1, `ViewInput` the new text, ...), then
   once more to draw the page as it is after the change, and the page gets the new HTML.

The browser keeps the focus and the caret where they were, and what is being typed is sent when
the typing stops, so typing feels normal. Events are sent one after the other, in order.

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
| `ViewRefresh seconds` | the page asks for a new turn that often, for values that change by themselves |
| `ViewStop`, `ViewClose`, `ViewUrl` | end after this turn, end now, the address |

## Routes beside the view

The view uses `/` and `/_vn/event`. Every other request runs the loop too, with `ViewTurn` 0, so
the routes of webnest work in the same loop:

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
  variables. Another tab shows a change when it gets its next turn (a click, or `ViewRefresh`).
- A click runs the loop twice: once to take it, once to draw. Code that should run once per click
  belongs inside `IF ViewButton(...) THEN`.
- viewnest listens on every address of the computer, as webnest does. For use beyond your own
  network, put it behind a proxy with HTTPS and a login.

[docs/reference.md](docs/reference.md) has every statement and function.

## Tests

`tests/cases` holds programs that start a view and talk to it over real connections, the way the
page does. CI runs them with the QBNex conformance runner on Windows, Linux and macOS.

## License

MIT
