' Every widget: the page, then events as the browser sends them.
'$IMPORT:'viewnest'
$CONSOLE:ONLY
'$INCLUDE:'client.bi'
DIM cells(1 TO 2, 1 TO 2) AS STRING, items(0 TO 2) AS STRING
cells(1, 1) = "Tea": cells(1, 2) = "40": cells(2, 1) = "Cake <b>": cells(2, 2) = "55"
items(0) = "one": items(1) = "two": items(2) = "three"
who$ = "Ann": volume = 5: size = 1
ViewApp "Widgets", 18411, 0
DO
    IF ViewPoll THEN
        ViewHeading "All widgets", 1
        ViewText "A paragraph with <tags> & 'quotes'"
        ViewNote "small print"
        who$ = ViewInput("Name", who$): IF ViewChanged THEN PRINT "[name changed to " + who$ + "]"
        IF ViewEntered THEN PRINT "[enter in name]"
        pin$ = ViewInput("PIN", pin$, "password")
        notes$ = ViewTextArea("Notes", notes$, 2): IF ViewChanged THEN PRINT "[notes changed]"
        sugar = ViewCheck("Sugar", sugar): IF ViewChanged THEN PRINT "[sugar" + STR$(sugar) + "]"
        drink = ViewSelect("Drink", "Coffee|Tea", drink): IF ViewChanged THEN PRINT "[drink" + STR$(drink) + "]"
        size = ViewRadio("Size", "S|M|L", size): IF ViewChanged THEN PRINT "[size" + STR$(size) + "]"
        volume = ViewSlider("Volume", volume, 0, 10, 0.5): IF ViewChanged THEN PRINT "[volume" + STR$(volume) + "]"
        row = ViewTable("Item|Price>", cells(), 2, row): IF ViewChanged THEN PRINT "[row" + STR$(row) + "]"
        pick = ViewList(items(), 3, pick): IF ViewChanged THEN PRINT "[pick" + STR$(pick) + "]"
        ViewProgress volume / 10, "volume"
        ViewProgress -1
        IF ViewButton("Go", "primary") THEN PRINT "[go clicked]": clicks = clicks + 1: ViewToast "Went" + STR$(clicks), "ok"
        ViewAlert "Clicks:" + STR$(clicks), "warn"
        ViewLink "Docs", "https://example.com/?a=1&b=2"
        ViewDivider
        ViewHtml "<em>raw</em>"
    END IF
    IF NOT tcBusy THEN
        IF stepNo > 0 THEN ShowAnswer what$
        stepNo = stepNo + 1
        SELECT CASE stepNo
            CASE 1: what$ = "the page": AskGet "/"
            CASE 2: what$ = "type a name": AskEvent "i:Name", "set", "Bo <i>"
            CASE 3: what$ = "enter": AskEvent "i:Name", "enter", "Bo"
            CASE 4: what$ = "click": AskEvent "b:Go", "click", ""
            CASE 5: what$ = "tick the box": AskEvent "c:Sugar", "set", "1"
            CASE 6: what$ = "select": AskEvent "s:Drink", "set", "2"
            CASE 7: what$ = "radio": AskEvent "r:Size", "set", "3"
            CASE 8: what$ = "slider out of range": AskEvent "l:Volume", "set", "99"
            CASE 9: what$ = "table row": AskEvent "g:Item|Price>", "set", "2"
            CASE 10: what$ = "list row": AskEvent "v:list", "set", "3"
            CASE 11: what$ = "notes": AskEvent "t:Notes", "set", "line 1" + CHR$(10) + "line 2"
            CASE 12: what$ = "a widget that is not there": AskEvent "b:Nothing", "click", ""
            CASE 13: what$ = "tick": AskEvent "", "tick", ""
            CASE ELSE: EXIT DO
        END SELECT
    ELSE
        dummy = Arrived
    END IF
LOOP
ViewClose
PRINT "turns:"; ViewTurns
SYSTEM
'$INCLUDE:'client.bm'
