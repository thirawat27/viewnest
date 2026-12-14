' Every widget of viewnest on one page, with a dark theme switch, a table
' and a clock that the program sends to the page every second.
'   qb run examples/gallery.bas
'$IMPORT:'viewnest'
$CONSOLE:ONLY
DIM cells(1 TO 4, 1 TO 3) AS STRING
FOR r = 1 TO 4: READ cells(r, 1), cells(r, 2), cells(r, 3): NEXT
DATA "Espresso","Hot","45.00","Thai tea","Iced","40.00","Croissant","Bakery","55.00","Water","Cold","10.00"
size = 2: volume = 40

ViewApp "Gallery"
ViewRefresh 1
DO WHILE ViewOpen
    dark = ViewCheck("Dark theme", dark)
    IF dark THEN ViewTheme "dark" ELSE ViewTheme "light"
    ViewHeading "viewnest gallery", 1
    ViewNote "The time is " + TIME$ + " (the program sends a new turn every second)."

    ViewRow
    ViewColumn
    ViewCard "Input"
    who$ = ViewInput("Name", who$)
    secret$ = ViewInput("Password", secret$, "password")
    age$ = ViewInput("Age", age$, "number")
    notes$ = ViewTextArea("Notes", notes$, 3)
    ViewEnd
    ViewEnd
    ViewColumn
    ViewCard "Choices"
    drink = ViewSelect("Drink", "Coffee|Tea|Cocoa", drink)
    size = ViewRadio("Size", "Small|Medium|Large", size)
    volume = ViewSlider("Volume", volume, 0, 100, 5)
    sugar = ViewCheck("With sugar", sugar)
    ViewEnd
    ViewEnd
    ViewEnd

    ViewCard "Table"
    row = ViewTable("Item|Kind|Price>", cells(), 4, row)
    IF row THEN ViewAlert "You chose " + cells(row, 1) + " for " + cells(row, 3) + " baht.", "ok"
    ViewEnd

    ViewCard "Buttons and messages"
    ViewRow
    IF ViewButton("Info") THEN ViewToast "Just so you know", "info"
    IF ViewButton("Save", "primary") THEN ViewToast "Saved", "ok"
    IF ViewButton("Delete", "danger") THEN ViewToast "Deleted", "error"
    ViewEnd
    ViewProgress volume / 100, _TOSTR$(volume) + "%"
    ViewProgress -1, "Busy"
    ViewAlert "A warning in a box", "warn"
    ViewLink "QBNex on GitHub", "https://github.com/thirawat27/QBNex"
    ViewEnd
LOOP
SYSTEM
