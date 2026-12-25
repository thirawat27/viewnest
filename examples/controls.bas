' The widgets that gallery.bas does not have: numbers,
' switches, tags, stars, ranges, files, tabs, a tree, code, Markdown, an
' element of your own and keys.
'   qb run examples/controls.bas
'$IMPORT:'viewnest'
$CONSOLE:ONLY
DIM tree(1 TO 6) AS STRING, visits(1 TO 7) AS DOUBLE, last(1 TO 7) AS DOUBLE
FOR i = 1 TO 6: READ tree(i): NEXT
DATA "Drinks","  Coffee","    Espresso","    Latte","  Tea","Cakes"
FOR i = 1 TO 7: READ visits(i), last(i): NEXT
DATA 120,90,135,110,98,105,160,120,210,150,240,205,180,170
days$ = "Mon|Tue|Wed|Thu|Fri|Sat|Sun": tags$ = "red|blue": picked$ = "1,3": stars = 4: guests# = 2

ViewApp "Controls"
ViewTheme "auto"
ViewWidth 900
DO WHILE ViewOpen
    ViewHeading "Controls", 1
    ViewHint "Ctrl+S saves too"
    save = ViewButton("Save", "primary")
    IF ViewKey("Ctrl+S") OR save THEN ViewToast "Saved", "ok"

    part = ViewTabs("Input|Show|Tree and files", part)
    SELECT CASE part
        CASE 1
            ViewGrid 2, 300
            ViewCard "One widget each"
            guests# = ViewNumber("Guests", guests#, 1, 12, 1)
            IF INSTR(mail$, "@") = 0 AND mail$ <> "" THEN ViewError "An address has an @ in it"
            ViewPlaceholder "you@example.com"
            mail$ = ViewInput("E-mail", mail$, "email")
            ViewSuggest "Bangkok|Chiang Mai|Phuket"
            city$ = ViewInput("City", city$)
            day$ = ViewInput("Day", day$, "date")
            loud = ViewSwitch("Sound", loud)
            ViewDisable NOT loud
            volume# = ViewSlider("Volume", volume#, 0, 10)
            ViewEnd
            ViewCard "Several values"
            picked$ = ViewMulti("On", "Coffee|Tea|Cocoa", picked$)
            tags$ = ViewTags("Tags", tags$)
            price$ = ViewRange("Price", price$, 0, 500, 10)
            stars = ViewRating("Stars", stars)
            ViewNote "From" + STR$(ViewLow(price$)) + " to" + STR$(ViewHigh(price$)) + " baht, " + tags$
            IF ViewConfirm("Clear", "Forget all of it?", "danger") THEN tags$ = "": picked$ = "": stars = 0
            ViewEnd
            ViewEnd
        CASE 2
            ViewRow
            ViewAvatar "Ann Lee"
            ViewAvatar "Ben Carter"
            ViewBadge "New"
            ViewBadge "Paid", "ok"
            ViewBadge "Late", "error"
            ViewEnd
            ViewChartData "This week", visits()
            ViewChartData "Last week", last()
            ViewChart "bar", "Visits", days$
            ViewDetails "Code", -1, "more"
            ViewCode "FOR i = 1 TO 3" + CHR$(10) + "    PRINT i < 2, " + CHR$(34) + "Hello" + CHR$(34) + CHR$(10) + "NEXT", "basic"
            ViewEnd
            ViewDetails "Markdown", 0, "more"
            ViewMarkdown "## Markdown" + CHR$(10) + "- **bold** and `code`" + CHR$(10) + "- <b>HTML</b> is text"
            ViewEnd
            ViewSpinner "Working"
            ViewSkeleton 2
        CASE 3
            leaf = ViewTree(tree(), 6, leaf)
            IF leaf THEN ViewNote "Chosen: " + LTRIM$(tree(leaf))
            IF ViewUpload("Files", "", -1) THEN files$ = files$ + ViewFileName + " (" + _TOSTR$(LEN(ViewFileData)) + " bytes)" + CHR$(10)
            IF files$ <> "" THEN ViewCode files$
            ' an element of your own: its value comes back with ViewEvent
            IF ViewEvent("like") THEN likes = likes + VAL(ViewEventValue)
            ViewHtml "<button class='vn-btn' data-vn='like' data-value='1'>&#9829; " + _TOSTR$(likes) + "</button>"
            ViewCopy "Copy the address", ViewUrl
    END SELECT
LOOP
SYSTEM
