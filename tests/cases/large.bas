' Rows past 32,767, the largest number a widget gives back: a click on one is
' ignored, and never comes back as a negative number. The names are written
' with their % here, as programs may.
'$IMPORT:'viewnest'
$CONSOLE:ONLY
'$INCLUDE:'client.bi'
DIM cells(1 TO 40000, 1 TO 1) AS STRING, items(1 TO 40000) AS STRING
ViewApp "Large", 18417, 0
t# = TIMER(.001)
DO
    IF ViewPoll THEN
        row = ViewTable%("Item", cells(), 40000, row)
        pick = ViewList%(items(), 40000, pick)
        size = ViewSelect%("Size", "S|M", 2) + ViewRadio%("Way", "Left|Right", 1)
        far = ViewList%(items(), 40000, 40000)
    END IF
    IF NOT tcBusy THEN
        IF stepNo > 0 THEN PRINT AnswerStatus$; " row"; row; " pick"; pick; size; far
        stepNo = stepNo + 1
        SELECT CASE stepNo
            CASE 1: AskEvent "g:Item", "set", "32767"
            CASE 2: AskEvent "g:Item", "set", "32768"
            CASE 3: AskEvent "v:list", "set", "32767"
            CASE 4: AskEvent "v:list", "set", "40000"
            CASE ELSE: EXIT DO
        END SELECT
    END IF
    dummy = Arrived
LOOP UNTIL ABS(TIMER(.001) - t#) > 50
ViewClose
SYSTEM
'$INCLUDE:'client.bm'
