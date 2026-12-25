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
| `ViewTurn` | -1 in a turn of the page; 0 in a turn for another request or another WebSocket (see Routes) |
| `ViewStop` | the app ends after this turn |
| `ViewClose` | the app ends now |
| `ViewUrl` | `http://localhost:8080/` |
| `ViewTitle title$` | the title of the browser tab |
| `ViewTheme theme$` | `light` (default), `dark`, or `auto`: what the computer of the visitor uses |
| `ViewColor part$, css$, [dark$]` | a colour of the theme: `accent`, `background`, `text`, `muted`, `card`, `line`, `selected`, `ok`, `warn` or `danger`. `css$` is a colour as CSS writes it (`#e91e63`, `teal`), `dark$` the one of the dark theme (the same when left out). Anything else is ignored |
| `ViewLanguage code$` | the language of the page and of its own words (Search, Next, Close, ...): `en` (default) or `th` |
| `ViewCss css$` | CSS of your own for the whole app; the last call counts |
| `ViewScript js$` | JavaScript of your own, run when a page is loaded; call it before the loop. See Elements of your own |
| `ViewWidth pixels` | the widest the page gets (760) |
| `ViewRefresh seconds` | a turn that often while nothing else draws for every page, sent to every open page; 0 stops it. A page without a WebSocket asks for it itself |
| `ViewUpdate` | a turn for every open page as soon as the loop runs (the next `ViewPoll` or `ViewOpen`), for what the program changed by itself; nothing when no page is open. At most about 30 turns a second come from it: more calls than that are drawn together |
| `ViewPages` | how many pages are open on the WebSocket |
| `ViewTurns` | how many turns of the page ran |

## Pages with addresses

| | |
|---|---|
| `ViewAddPage address$, [title$]` | an address of the app beside `/`, such as `/orders` or `/orders/:id` (a part with `:` takes anything). Those with a title are the links of `ViewNav`; `/` can be added too, for its title. After `ViewApp`, before the loop |
| `ViewPage(address$)` | -1 when the page being drawn has this address |
| `ViewParam(name$)` | what `:name` took in the `ViewPage` that was -1 |
| `ViewPath` | the address of the page being drawn, without the query |
| `ViewQuery(name$, [missing$])` | a value of the query: `2` for `page` in `/orders?page=2` |
| `ViewGo address$` | takes the page that sent the event to another address: one of the app in place, any other by loading it. In a turn of `ViewUpdate` or `ViewRefresh`, every open page |
| `ViewNav` | links to the pages with a title, the one shown marked |
| `ViewCrumbs titles$, addresses$` | where the page is: `ViewCrumbs "Home\|Orders\|No. 7", "/\|/orders"`; the last title is the page itself |

```basic
ViewApp "Shop"
ViewAddPage "/", "Home"
ViewAddPage "/orders", "Orders"
ViewAddPage "/orders/:id"
DO WHILE ViewOpen
    ViewNav
    IF ViewPage("/") THEN ViewText "Welcome"
    IF ViewPage("/orders") THEN ViewLink "Order 7", "/orders/7"
    IF ViewPage("/orders/:id") THEN ViewText "Order " + ViewParam("id")
LOOP
```

Back and Forward of the browser work, and an address can be reloaded or sent to somebody. An
address that is not added comes to the program as another request (`ViewTurn` 0). An event at an
address that is not one of the app counts as one at `/`.

## Visitors

Plain variables are the same for everybody. What belongs to one visitor is kept by name:

| | |
|---|---|
| `ViewSet name$, value$` | keeps a value for the visitor of this turn |
| `ViewGet(name$, [missing$])` | the value kept, `missing$` when there is none |
| `ViewVisitor` | 22 letters that are the same in all tabs of this browser and after a reload |

```basic
me$ = ViewInput("Your name", ViewGet("name", "Guest"))
ViewSet "name", me$
```

The first use of one of them gives the browser a cookie, `vn_visitor` (random, `HttpOnly`,
`SameSite=Lax`, one year), and from then on the page of every visitor is drawn in a turn of its own.
The values are kept in memory until the program ends, those of the last 10,000 visitors. The cookie
says which browser it is, not who sits in front of it: it is no login.

## Turns

| what came | turns of the loop | what is sent |
|---|---|---|
| `GET /` | one, that draws | the whole page |
| a page opens its WebSocket (`/_vn/ws`) | one, that draws | the drawing to that page |
| a click, a change, Enter, a form or an edited cell, on the WebSocket | one that takes the event and draws nothing, then one that draws | the drawing to that page as `r`, to every other page as `p` |
| the same as `POST /_vn/event` | the same | the HTML as the answer, to every page as `p` |
| a refresh (`tick`) or a new address (`go`), on the WebSocket or as a POST | one, that draws | the drawing to that page only |
| `ViewRefresh` or `ViewUpdate` | one, that draws | the drawing to every page as `p` |
| a file (`POST /_vn/upload`) | the same as a click, for each file | the HTML as the answer, to every page as `p` |
| `GET` of an address of `ViewAddPage` | one, that draws | the whole page |
| a page closes its WebSocket | none | |
| anything else (other requests, events of other WebSockets) | one, with `ViewTurn` 0; widgets draw nothing and give back the values they were given | what a `Route` answers, else 404 |

One turn draws for all pages that show the same address (and, once `ViewGet`, `ViewSet` or
`ViewVisitor` was used, the same visitor); the others get a turn of their own, so with pages at
several addresses there is more than one turn that draws.

The event a page sends is `e` (the widget's name), `k` (`click`, `set`, `enter`, `form`, `cell`,
`act`, `say`, `go` or `tick`), `v` (the value) and `g` (the address it shows; `/` when it is left
out), form-encoded: `e=b%3ASave&k=click&v=`, as a text message of the WebSocket or as the
body of `POST /_vn/event` (answered `403` when its `Origin` is not the `Host`). A message of the program is `r` (the answer to that page's own event) or
`p` (anything else), a line end, and the HTML inside `<main>`. The toasts of a turn go only with
the `r` answer or the answer of the POST, unless the turn was for every page.

The script of viewnest connects with `d=1` in the address and gets binary messages with only what
is different from the drawing it has: a page of 5,000 widgets is sent 16 bytes for one that
changed. A `p` without any difference is not sent. The program keeps the last drawing of the open
pages for this, once for all that show the same, and at most 64 MB; beyond that a page is sent all
of it. This form belongs to the script and may change. A program that connects without `d=1` gets
the text messages above.

The page sends its events over the WebSocket while it is open, and as POSTs while it is not. When
the socket drops the page is greyed out, asks for a refresh with a POST, and connects again after
0.5 s, then waiting twice as long each time up to 5 s. The WebSocket takes only pages from the
address of the program itself (webnest checks the `Origin`).

## Widgets

A widget's name is its kind and caption (`b:Save`); a second widget of the same kind and caption in
a turn is `b:Save#2`. `ViewId key$` names the next widget instead.

| | gives back |
|---|---|
| `ViewButton(caption$, [style$])` | -1 in the turn of its click. `style$`: `primary`, `danger` |
| `ViewInput(caption$, value$, [kind$])` | the text. `kind$` is the type of the HTML input: `text` (default), `password`, `number`, `email`, `date`, `time`, `datetime-local`, `month`, `week`, `search`, `tel`, `url`, `color` |
| `ViewNumber(caption$, value#, [low#], [high#], [step#])` | a number between `low#` and `high#` (the nearest when it is outside), sent with Enter or when the box is left |
| `ViewTextArea(caption$, value$, [rows])` | the text (4 rows) |
| `ViewCheck(caption$, ticked)` | -1 or 0 |
| `ViewSwitch(caption$, on)` | the same as a switch |
| `ViewSelect(caption$, choices$, chosen)` | 1 to the number of choices; 0 shows an empty choice |
| `ViewRadio(caption$, choices$, chosen)` | 1 to the number of choices, 0 none |
| `ViewMulti(caption$, choices$, chosen$)` | a box to tick for each choice; the numbers of the ticked ones: `"1,3"`. `ViewPicked(chosen$, 3)` is -1 when 3 is one of them |
| `ViewTags(caption$, tags$)` | words the visitor types, each with a button that removes it: `"red\|blue"`. Enter or a comma ends a word; at most 100 words of 100 characters |
| `ViewRating(caption$, value, [stars])` | 1 to `stars` (5), 0 none yet |
| `ViewRange(caption$, value$, low#, high#, [step#])` | two handles: `"20,80"`. `ViewLow(value$)` and `ViewHigh(value$)` give the numbers; `""` is all of it |
| `ViewSlider(caption$, value#, low#, high#, [step#])` | the value, kept between `low#` and `high#` |
| `ViewTable(headers$, cells$(), rows, chosen, [options$])` | the row clicked (1 is the first, 0 none). `cells$(row, column)` from `cells$(1, 1)`, also when the array begins at 0; a header ending in `>` puts its column on the right. `options$`: see Tables |
| `ViewList(items$(), count, chosen)` | the item clicked (1 is the first, 0 none); items from the first element of the array |
| `ViewTree(items$(), count, chosen, [opened])` | the item clicked. Two spaces before an item put it one level deeper. `opened` 0 shows only the first level at first |
| `ViewTabs(tabs$, chosen)` | the number of the open tab; draw what is on it after |
| `ViewPager(page, pages)` | 1 to `pages`: buttons for the pages of a long list |
| `ViewConfirm(caption$, question$, [style$])` | a button that asks first; -1 in the turn after the visitor said yes |
| `ViewKey(keys$)` | -1 in the turn after the keys were pressed: `Ctrl+S`, `F2`, `?`. Keys without Ctrl or Alt do nothing in a text box. The browser keeps some for itself (Ctrl+W, Ctrl+T) |
| `ViewChat(caption$, who$(), messages$(), count, [me$])` | the message sent in this turn, else `""`. Shows `count` messages, those of `me$` on the right |
| `ViewUpload(caption$, [accept$], [several])` | -1 in the turn a file has come, one turn for each. See Files |
| `ViewChanged` | -1 when the widget just drawn changed in this turn (or its button was clicked) |
| `ViewEntered` | -1 when Enter was pressed in the `ViewInput` or `ViewNumber` just drawn |

A choice, row or item that is not there, and a slider value that is not a number, are ignored: the
widget keeps the value it had. Rows and items above 32,767 are shown but cannot be chosen: a click
on one is ignored too, and a `chosen` above that counts as 0. Show long lists in pages.

Text boxes send their text 0.35 s after the typing stops, when they lose the focus, before any
click, and with Enter. Sliders send when the handle is let go. A text box that has the focus keeps what is typed
in it until the program has had it, so HTML that comes meanwhile (from another page, a refresh)
does not undo the typing.

Bytes from a visitor that are not UTF-8 come as `?`.

### About the next widget

| | |
|---|---|
| `ViewHint text$` | small text below it |
| `ViewError text$` | what is wrong with its value, in red below it; `""` for nothing |
| `ViewPlaceholder text$` | grey text in it while it is empty |
| `ViewSuggest words$` | words the browser offers in a `ViewInput` |
| `ViewRequired` | it has to be filled in before its form is sent. The browser sees to that: a program that needs the value looks for itself too |
| `ViewDisable [off]` | it cannot be used, and what a page sends for it is ignored; 0 for "it can" |

They are for widgets with a caption: buttons, boxes, choices, sliders and the like; not for tables,
lists, trees, tabs and chats.

### Forms

Between `ViewForm` and `ViewEnd` the widgets send nothing by themselves. `ViewSubmit(caption$,
[style$])` is the button that sends them: all their values come in one turn, in which it is -1.
Enter in a text box does the same. Put `ViewSubmit` after the widgets, so they have their new values.

```basic
ViewForm
IF tried AND INSTR(mail$, "@") = 0 THEN ViewError "Not an e-mail address"
mail$ = ViewInput("E-mail", mail$, "email")
IF ViewSubmit("Save") THEN
    tried = -1
    IF INSTR(mail$, "@") THEN ViewToast "Saved", "ok"
END IF
ViewEnd
```

### Tables

`options$` of `ViewTable`, separated by `|`:

| | |
|---|---|
| `sort` | a click on a header sorts, numbers as numbers; another one turns it round |
| `search` | a box that leaves only the rows with what is typed |
| `pages:20` | 20 rows on a page |
| `edit:2,3` | columns 2 and 3 are boxes to type in; the text goes to `cells$` |
| `buttons:Edit,Delete` | buttons in every row |

Sorting, searching and turning pages happen in the browser, for each tab by itself, and need no
turn. The numbers of rows are always those of `cells$`. After `ViewTable`, `ViewTableAction` is the
button clicked, or `edit` when a cell was changed, else `""`; `ViewTableRow` is its row and
`ViewTableColumn` the column of the cell. The text of a cell is what the visitor typed: check it.

```basic
row = ViewTable("Item|Price>", cells$(), rows, row, "sort|search|pages:20|edit:2|buttons:Delete")
IF ViewTableAction = "Delete" THEN deleted = ViewTableRow
```

### Files

In the turn `ViewUpload` is -1, `ViewFileName` is the name of the file without folders and without
signs a file name may not have, `ViewFileData` its bytes and `ViewFileType` what the browser says it
is (`image/png`). The visitor chose the name: it can be that of a file the program has already.
`accept$` (`".csv,.txt"`, `"image/*"`) is only what the browser offers. Files over 8 MB are refused;
`WebMaxBody` of webnest changes that.

`ViewDownload name$, bytes$, [type$]` gives the page that sent this event a file to save. It can be
fetched for a minute. The type comes from the name when it is left out.

```basic
IF ViewUpload("Photo", "image/*") THEN ViewToast ViewFileName + ":" + STR$(LEN(ViewFileData)) + " bytes"
IF ViewButton("Export") THEN ViewDownload "report.csv", "Item,Price" + CHR$(10)
```

### Elements of your own

`ViewEvent(name$)` is -1 in the turn an element of your own sent something, and `ViewEventValue` is
what it sent. In `ViewHtml`, an element with `data-vn='like'` sends its `data-value` when it is
clicked, and an input with `data-vn` its value when it changes. In `ViewScript`,
`viewnest.send(name, value)` does the same, `viewnest.go(address)` shows another page, and the
document gets the event `viewnest:draw` after every drawing that is sent to the page. An element with `data-own` keeps what a
script put in it.

```basic
ViewHtml "<button class='vn-btn' data-vn='like' data-value='1'>Like</button>"
IF ViewEvent("like") THEN likes = likes + VAL(ViewEventValue)
```

## Text

| | |
|---|---|
| `ViewHeading text$, [level]` | `<h1>` to `<h6>` (2) |
| `ViewText text$` | a paragraph |
| `ViewNote text$` | small grey text |
| `ViewLink text$, url$` | a link that opens in a new tab, or in place when it is a page of the app (`ViewAddPage`). An address that runs a script (`javascript:`, `data:`) becomes `#` |
| `ViewAlert text$, [kind$]` | a box on the page |
| `ViewToast text$, [kind$]` | a message in the corner for three seconds, shown with the next answer |
| `ViewProgress fraction#, [text$]` | a bar from 0 to 1; below 0 moves without an end |
| `ViewDivider` | a line |
| `ViewBadge text$, [kind$]` | a word in a frame |
| `ViewMetric label$, value$, [change$]` | a number that matters, large. `change$` is green when it starts with `+`, red with `-` |
| `ViewSteps steps$, current` | the steps of a job; those before `current` are done |
| `ViewAvatar name$, [image$]` | a round picture, or the first letters of the name |
| `ViewCode text$, [language$]` | lines of a program as they are, with a button that copies them |
| `ViewMarkdown text$` | Markdown, as `MarkdownHtml` of webnest reads it; HTML in it shows as text |
| `ViewCopy caption$, text$` | a button that copies `text$` to the clipboard of the visitor |
| `ViewSpinner [text$]` | a wheel that turns |
| `ViewSkeleton [lines]` | grey bars in the place of text that is still to come (3) |
| `ViewHtml html$` | HTML as it is; escape text in it with `HtmlText` |

`kind$` is `info` (default), `ok`, `warn` or `error`. All other text is escaped.

## Pictures and sound

`ViewImage source$, [alt$], [pixels]`, `ViewVideo source$` and `ViewAudio source$`. The source is a
file on the computer of the program, an address (`https://...`), or bytes the program has, as
`ViewDataUrl(bytes$, type$)`. `alt$` says what is on a picture, for those who cannot see it; `pixels`
is its width (0: its own). A file gets an address that cannot be guessed (`/_vn/media/...`), only the
files named are served, and in parts when the browser asks (`Range`), so a video can be wound. Do not
give a text a visitor typed as the source, nor as the picture of `ViewAvatar`: the name of a file on
your computer would show that file.

## Charts

`ViewChartData name$, values#(), [count]` gives the numbers of one line or set of bars, up to 8 of
them, and `ViewChart kind$, title$, labels$` draws them: `line`, `area`, `bar` or `pie` (the first
numbers only; from the 8th part on they are one, "Other"). The labels are below the numbers, or name
the parts of a pie. The axis is chosen by the module; bars and areas stand on 0. The values show
under the mouse, and readers of the screen get a table; both are left out above 400 numbers. A number
of 1E+100 or more counts as 0.

```basic
DIM sales(1 TO 3) AS DOUBLE
sales(1) = 120: sales(2) = 180: sales(3) = 150
ViewChartData "Sales", sales()
ViewChart "bar", "Sales by month", "Jan|Feb|Mar"
```

## With other packages: viewnest_frames, viewnest_codes, viewnest_extra

Each of them is imported instead of `viewnest` and brings it along. A program compiles only what it
imports: dataframe is large, codemark is small.

`'$IMPORT:'viewnest_frames'`: what [dataframe](https://github.com/thirawat27/dataframe) makes.

| | |
|---|---|
| `ViewFrame(frame, chosen, [options$], [columns$])` | a frame as a table, all of it or `columns$` (`"name, price"`). Gives back the chosen row, 1 the first (row 0 of the frame), 0 none. `options$` as in `ViewTable`; what is typed in a cell goes to the frame, in a column of numbers only a number |
| `ViewChartFrame kind$, title$, frame, x$, ys$` | a `ViewChart` of the columns `ys$` (`"sales, costs"`) with the column `x$` as labels. A missing number counts as 0 |
| `ViewPlot chart, [alt$], [pixels]` | a chart of `DF_Chart`, for the kinds `ViewChart` does not have (`scatter`, `hist`) |

`'$IMPORT:'viewnest_codes'`: what [codemark](https://github.com/thirawat27/codemark) makes.

| | |
|---|---|
| `ViewQr text$, [alt$], [pixels], [level$]` | a QR code, 200 pixels wide. A text that does not fit shows the reason |
| `ViewBarcode bars$, [alt$], [pixels]` | a barcode of what `Ean13Bars`, `Code128Bars` and the others of codemark give, in its own width when `pixels` is 0. `""`, no code, shows the reason |

`'$IMPORT:'viewnest_extra'` is both:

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

| | |
|---|---|
| `ViewCard title$` | a card, until `ViewEnd` |
| `ViewRow` | side by side, until `ViewEnd`; wraps on narrow screens |
| `ViewColumn` | a column in a row, until `ViewEnd` |
| `ViewGrid [columns], [minPixels]` | cells of the same width, each widget or card in one, until `ViewEnd`: at most `columns` (3), fewer when they would be narrower than `minPixels` (200) |
| `ViewDetails title$, [opened], [group$]` | a part that opens and closes, until `ViewEnd`; of those with the same `group$` only one is open (an accordion) |
| `ViewSidebar` | a bar at the left side of the window, until `ViewEnd`; at the top on a phone |
| `ViewModal(title$, opened)` | a window over the page while `opened` is not 0. When it gives -1 its widgets follow, until `ViewEnd`; 0 after the visitor closed it |
| `ViewEnd` | ends the last one; those left open are ended at the end of the turn |

## The page

The page is one HTML file with its CSS and a small script, served by viewnest; it loads nothing
from the internet. A program that calls `WebGzip` of webnest sends it packed, for visitors on a slow
line. The look follows the colours of the theme (CSS variables `--bg`, `--fg`,
`--card`, `--line`, `--accent`, ...); `ViewColor` changes them, and `ViewCss` adds rules.

New HTML does not replace the page: what is the same stays, so the focus, the scroll, an open
`ViewDetails` and a video that plays are left alone. Widgets have labels and roles for readers of
the screen. Tab goes through them; the arrows, Home, End, Enter and the space bar work in tables,
lists, trees and tabs, and Escape closes a `ViewModal`.
