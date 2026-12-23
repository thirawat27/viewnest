' ViewUpdate after a page was drawn, before it is sent: work done right after
' the drawing turn. The page must end with the last step.
'$IMPORT:'viewnest'
$CONSOLE:ONLY
DIM a AS STRING, got AS STRING, crlf AS STRING, t AS DOUBLE, i AS LONG, p AS LONG
crlf = CHR$(13) + CHR$(10)
ViewApp "Update", 18416, 0
c& = _OPENCLIENT("TCP/IP:18416:127.0.0.1")
a = "GET /_vn/ws HTTP/1.1" + crlf + "Host: t" + crlf + "Upgrade: websocket" + crlf + "Connection: Upgrade" + crlf + "Sec-WebSocket-Version: 13" + crlf + "Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==" + crlf + crlf
PUT #c&, , a
FOR last = 1 TO 6
    n = 0: got = "": t = TIMER(.001)
    DO
        IF ViewPoll THEN ViewText "step" + STR$(last) + STR$(n)
        IF n < last AND ViewPages > 0 THEN n = n + 1: ViewUpdate
        GET #c&, , a: got = got + a
    LOOP UNTIL ABS(TIMER(.001) - t) > 0.4
    p = 0: i = INSTR(got, "<p>step")
    DO WHILE i: p = i: i = INSTR(i + 1, got, "<p>step"): LOOP
    PRINT "after"; last; "steps the page shows "; MID$(got, p + 3, INSTR(p + 3, got + "<", "<") - p - 3)
NEXT

' a loop that asks in every turn: requests are still answered, and the turns
' do not run as fast as they can
turns = 0: t = TIMER(.001)
h& = _OPENCLIENT("TCP/IP:18416:127.0.0.1")
a = "GET /hello HTTP/1.1" + crlf + "Host: t" + crlf + crlf
PUT #h&, , a
got = ""
DO
    IF ViewPoll THEN
        IF ViewTurn THEN turns = turns + 1: ViewText "turn" + STR$(turns)
        IF Route("GET", "/hello") THEN Reply "hello"
        ViewUpdate
    END IF
    GET #h&, , a: got = got + a
    GET #c&, , a
LOOP UNTIL ABS(TIMER(.001) - t) > 1
PRINT "always asking: "; RIGHT$(got, 5); turns > 3; turns < 40
ViewClose
SYSTEM
