# Reference

Every statement and function of viewnest. `[...]` may be left out. Lists in a string are separated
by `|`. Names that start with `vn` are the module's own and may change. viewnest imports
[webnest](https://github.com/thirawat27/webnest), so its statements and functions are there too.

## The app

| | |
|---|---|
| `ViewApp title$, [port], [openBrowser]` | starts webnest on `port` (8080) and opens the browser at `ViewUrl` (`start`, `open` or `xdg-open`). `openBrowser` 0, or the environment variable `VIEWNEST_NO_BROWSER`, only prints the address. Request lines are not printed (`WebQuiet`) |
| `ViewOpen` | waits for the next turn: -1, or 0 after `ViewStop` |
| `ViewPoll` | -1 when a turn is there now, else 0 at once |
| `ViewTurn` | -1 in a turn of the page; 0 in a turn for another request (see Routes) |
| `ViewStop` | the app ends after this turn |
| `ViewClose` | the app ends now |
| `ViewUrl` | `http://localhost:8080/` |
| `ViewTitle title$` | the title of the browser tab |
| `ViewTheme theme$` | `light` (default) or `dark` |
| `ViewWidth pixels` | the widest the page gets (760) |
| `ViewRefresh seconds` | the page asks for a turn that often while nothing else happens; 0 stops it |
| `ViewTurns` | how many turns of the page ran |

## Turns

| request | turns of the loop | answer |
|---|---|---|
| `GET /` | one, that draws | the whole page |
| `POST /_vn/event` with a click, a change or Enter | one that takes the event and draws nothing, then one that draws | the HTML inside `<main>` |
| `POST /_vn/event` that asks for a refresh | one, that draws | the HTML inside `<main>` |
| anything else | one, with `ViewTurn` 0; widgets draw nothing and give back the values they were given | what a `Route` answers, else 404 |

The event a page sends is `e` (the widget's name), `k` (`click`, `set`, `enter` or `tick`) and `v`
(the value), as a form.

## Widgets

A widget's name is its kind and caption (`b:Save`); a second widget of the same kind and caption in
a turn is `b:Save#2`. `ViewId key$` names the next widget instead.

| | gives back |
|---|---|
| `ViewButton(caption$, [style$])` | -1 in the turn of its click. `style$`: `primary`, `danger` |
| `ViewInput(caption$, value$, [kind$])` | the text. `kind$` is the type of the HTML input: `text` (default), `password`, `number`, `email`, `date`, `time`, `search`, `tel`, `url`, `color` |
| `ViewTextArea(caption$, value$, [rows])` | the text (4 rows) |
| `ViewCheck(caption$, ticked)` | -1 or 0 |
| `ViewSelect(caption$, choices$, chosen)` | 1 to the number of choices; 0 shows an empty choice |
| `ViewRadio(caption$, choices$, chosen)` | 1 to the number of choices, 0 none |
| `ViewSlider(caption$, value#, low#, high#, [step#])` | the value, kept between `low#` and `high#` |
| `ViewTable(headers$, cells$(), rows, chosen)` | the row clicked (1 is the first, 0 none). `cells$(row, column)` from the first element of each dimension; a header ending in `>` puts its column on the right |
| `ViewList(items$(), count, chosen)` | the item clicked (1 is the first, 0 none); items from the first element of the array |
| `ViewChanged` | -1 when the widget just drawn changed in this turn (or its button was clicked) |
| `ViewEntered` | -1 when Enter was pressed in the `ViewInput` just drawn |

Text boxes send their text 0.35 s after the typing stops, when they lose the focus, before any
click, and with Enter. Sliders send when the handle is let go.

## Text

| | |
|---|---|
| `ViewHeading text$, [level]` | `<h1>` to `<h6>` (2) |
| `ViewText text$` | a paragraph |
| `ViewNote text$` | small grey text |
| `ViewLink text$, url$` | a link that opens in a new tab |
| `ViewAlert text$, [kind$]` | a box on the page |
| `ViewToast text$, [kind$]` | a message in the corner for three seconds, shown with the next answer |
| `ViewProgress fraction#, [text$]` | a bar from 0 to 1; below 0 moves without an end |
| `ViewDivider` | a line |
| `ViewHtml html$` | HTML as it is; escape text in it with `HtmlText` |

`kind$` is `info` (default), `ok`, `warn` or `error`. All other text is escaped.

## Layout

| | |
|---|---|
| `ViewCard title$` | a card, until `ViewEnd` |
| `ViewRow` | side by side, until `ViewEnd`; wraps on narrow screens |
| `ViewColumn` | a column in a row, until `ViewEnd` |
| `ViewEnd` | ends the last one; those left open are ended at the end of the turn |

## The page

The page is one HTML file with its CSS and a small script, served by viewnest; it loads nothing
from the internet. The look follows the colours of the theme (CSS variables `--bg`, `--fg`,
`--card`, `--line`, `--accent`, ...); `ViewHtml "<style>...</style>"` can change them.
