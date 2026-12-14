' Routes of webnest beside the view, ViewTurn, and ViewStop with ViewOpen.
' Without a page on the WebSocket, ViewPages is 0 and ViewUpdate does nothing.
'$IMPORT:'viewnest'
$CONSOLE:ONLY
'$INCLUDE:'client.bi'
ViewApp "Routes", 18413, 0
DO
    IF ViewPoll THEN
        IF NOT ViewTurn THEN
            PRINT "[other request " + RequestMethod + " " + RequestPath + "]"
            IF Route("GET", "/api/count") THEN ReplyJson "{" + JsonPair("count", _TOSTR$(count)) + "}"
        END IF
        IF ViewButton("Add") THEN count = count + 1
        ViewText "count" + STR$(count)
        IF ViewButton("Stop") THEN PRINT "[stop]": ViewStop
        ViewUpdate
        IF ViewPages THEN PRINT "[pages" + STR$(ViewPages) + "]"
    END IF
    IF NOT tcBusy THEN
        IF stepNo > 0 THEN ShowAnswer what$
        stepNo = stepNo + 1
        SELECT CASE stepNo
            CASE 1: what$ = "add": AskEvent "b:Add", "click", ""
            CASE 2: what$ = "the api": AskGet "/api/count"
            CASE 3: what$ = "a page that is not there": AskGet "/nothing"
            CASE 4: what$ = "a GET of the event address": AskGet "/_vn/event"
            CASE 5: what$ = "a GET of the socket address that is not a WebSocket": AskGet "/_vn/ws"
            CASE 6: what$ = "stop": AskEvent "b:Stop", "click", ""
            CASE ELSE: EXIT DO
        END SELECT
    ELSE
        dummy = Arrived
    END IF
LOOP
PRINT "open after stop:"; ViewOpen
SYSTEM
'$INCLUDE:'client.bm'
