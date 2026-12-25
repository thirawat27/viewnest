' The options of ViewTable: what the page is told, buttons in rows, cells to
' type in, and events for cells and buttons that are not there.
'$IMPORT:'viewnest'
$CONSOLE:ONLY
'$INCLUDE:'client.bi'
DIM cells(0 TO 3, 0 TO 2) AS STRING
cells(1, 1) = "Tea": cells(1, 2) = "40": cells(2, 1) = "Cake <b>": cells(2, 2) = "55": cells(3, 1) = "not shown"
ViewApp "Grid", 18423, 0
DO
    IF ViewPoll THEN
        row = ViewTable("Item|Price>", cells(), 2, row, "sort|search|pages:10|edit:2|buttons:Open,Delete 'it'")
        IF ViewChanged THEN PRINT "[changed, row"; row; "]"
        IF ViewTableAction <> "" THEN PRINT "["; ViewTableAction; ViewTableRow; ViewTableColumn; cells(1, 2); " "; cells(2, 2); "]"
        x = ViewTable("Plain", cells(), 1, 0)
        IF ViewTableAction <> "" OR ViewTableRow <> 0 THEN PRINT "[left over]"
        x = ViewTable("Odd", cells(), 1, 0, "pages:x||colour|edit:9")
    END IF
    IF NOT tcBusy THEN
        IF stepNo = 1 THEN ShowAnswer what$
        IF stepNo > 1 THEN PRINT what$ + ": " + AnswerStatus$
        stepNo = stepNo + 1
        SELECT CASE stepNo
            CASE 1: what$ = "the page": AskGet "/"
            CASE 2: Try "act", "2,1"
            CASE 3: Try "act", "1,2"
            CASE 4: Try "act", "1,3"
            CASE 5: Try "act", "3,1"
            CASE 6: Try "act", ""
            CASE 7: Try "cell", "2,2,1,5 <b>"
            CASE 8: Try "cell", "2,2,1,5 <b>"
            CASE 9: Try "cell", "1,1,no"
            CASE 10: Try "cell", "3,2,no"
            CASE 11: Try "cell", "-1,2,no"
            CASE 12: Try "cell", "1,2"
            CASE 13: Try "cell", "99999999999999999999,2,no"
            CASE 14: Try "set", "2"
            CASE ELSE: EXIT DO
        END SELECT
    ELSE
        dummy = Arrived
    END IF
LOOP
PRINT cells(1, 1); " "; cells(1, 2); " "; cells(2, 2); " "; cells(3, 2); "."
ViewClose
SYSTEM

SUB Try (kind AS STRING, value AS STRING)
    SHARED what$
    what$ = kind + " " + value
    AskEvent "g:Item|Price>", kind, value
END SUB
'$INCLUDE:'client.bm'
