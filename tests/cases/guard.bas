' Events that no page of the view would send (numbers that are not there,
' another web site), and what the widgets leave alone.
'$IMPORT:'viewnest'
$CONSOLE:ONLY
'$INCLUDE:'client.bi'
DIM cells(1 TO 2, 1 TO 1) AS STRING, items(0 TO 1) AS STRING
cells(1, 1) = "Tea": cells(2, 1) = "Cake": items(0) = "one": items(1) = "two"
level& = 9: rows& = 50: count& = 60
long$ = "&H11111111111111111"
size = 1: volume# = 5
ViewApp "Guard", 18415, 0
DO
    IF ViewPoll THEN
        ViewHeading "Guard", level&
        size = ViewSelect("Size", "S|M", size): changed = ViewChanged
        way = ViewRadio("Way", "Left|Right", way): changed = changed OR ViewChanged
        volume# = ViewSlider("Volume", volume#, 0, 10, 0.1): changed = changed OR ViewChanged
        row = ViewTable("Item", cells(), rows&, row): changed = changed OR ViewChanged
        pick = ViewList(items(), count&, pick): changed = changed OR ViewChanged
        FOR i = 1 TO 3
            IF ViewButton("Delete") THEN PRINT "[delete"; i; "]"
        NEXT
        IF ViewButton("Delete#2") THEN PRINT "[the button Delete#2]"
        IF changed THEN PRINT "[size"; size; " way"; way; " volume"; volume#; " row"; row; " pick"; pick; "]"
    END IF
    IF NOT tcBusy THEN
        IF stepNo > 0 THEN PRINT what$ + ": " + AnswerStatus$
        stepNo = stepNo + 1
        SELECT CASE stepNo
            CASE 1: Try "s:Size", "99"
            CASE 2: Try "s:Size", "-1"
            CASE 3: Try "s:Size", "1.5"
            CASE 4: Try "s:Size", long$
            CASE 5: Try "r:Way", "3"
            CASE 6: Try "r:Way", long$
            CASE 7: Try "g:Item", "3"
            CASE 8: Try "g:Item", long$
            CASE 9: Try "v:list", "3"
            CASE 10: Try "v:list", long$
            CASE 11: Try "l:Volume", long$
            CASE 12: Try "l:Volume", "ten"
            CASE 13: Try "s:Size", "2"
            CASE 14: Try "g:Item", "2"
            CASE 15: Try "l:Volume", "2.5e0"
            CASE 16: FromSite "http://evil.example"
            CASE 17: FromSite "null"
            CASE 18: FromSite "http://LOCALHOST:18415"
            CASE 19: what$ = "third Delete": AskEvent "b:Delete#3", "click", ""
            CASE 20: what$ = "Delete#2 is taken": AskEvent "b:Delete#2#2", "click", ""
            CASE ELSE: EXIT DO
        END SELECT
    ELSE
        dummy = Arrived
    END IF
LOOP
PRINT "still the program's:"; level&; rows&; count&
ViewClose
SYSTEM

SUB Try (id AS STRING, value AS STRING)
    SHARED what$
    what$ = id + " = " + value
    AskEvent id, "set", value
END SUB

' A click as a page of another site can send it.
SUB FromSite (origin AS STRING)
    SHARED what$
    DIM b AS STRING, crlf AS STRING
    crlf = CHR$(13) + CHR$(10)
    what$ = "click from " + origin
    b = "e=b:Delete&k=click&v="
    Send "POST /_vn/event HTTP/1.1" + crlf + "Host: localhost:18415" + crlf + "Origin: " + origin + crlf + "Content-Type: application/x-www-form-urlencoded" + crlf + "Content-Length: " + LTRIM$(STR$(LEN(b))) + crlf + crlf + b
END SUB
'$INCLUDE:'client.bm'
