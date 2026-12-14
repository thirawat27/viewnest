' Rows, columns and cards, names of widgets, the title, the theme and the
' refresh of the page.
'$IMPORT:'viewnest'
$CONSOLE:ONLY
'$INCLUDE:'client.bi'
ViewApp "Layout <1>", 18412, 0
ViewTheme "Dark"
ViewWidth 600
ViewRefresh 2.5
DO
    IF ViewPoll THEN
        ViewCard "Card 'A'"
        ViewRow
        ViewColumn
        IF ViewButton("Save") THEN PRINT "[first save]"
        ViewEnd
        ViewColumn
        IF ViewButton("Save") THEN PRINT "[second save]"
        FOR i = 1 TO 2
            ViewId "del" + _TOSTR$(i)
            IF ViewButton("Delete", "danger") THEN PRINT "[delete" + STR$(i) + "]"
        NEXT
        ' the column, the row and the card are left open: the page closes them
        IF stepNo = 3 THEN ViewTitle "Renamed"
    END IF
    IF NOT tcBusy THEN
        IF stepNo > 0 THEN ShowAnswer what$
        stepNo = stepNo + 1
        SELECT CASE stepNo
            CASE 1: what$ = "the page": AskGet "/"
            CASE 2: what$ = "the second Save": AskEvent "b:Save#2", "click", ""
            CASE 3: what$ = "the second Delete": AskEvent "b:del2", "click", ""
            CASE ELSE: EXIT DO
        END SELECT
    ELSE
        dummy = Arrived
    END IF
LOOP
ViewClose
SYSTEM
'$INCLUDE:'client.bm'
