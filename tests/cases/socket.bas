' The WebSocket of the page, with the ws client of QBNex (2.4.1 or later) as
' the browser: the program starts a copy of itself as the view (Ws_Connect
' waits for its answer, so they cannot share one loop) and talks to it as two
' pages. The view writes what it has to say in serve.log, shown at the end.
'$IMPORT:'viewnest'
'$IMPORT:'ws'
$CONSOLE:ONLY
DIM SHARED prev(1 TO 3) AS STRING
IF LEFT$(COMMAND$, 5) = "serve" THEN Serve: SYSTEM

' (sh shares the output of the test with the copy; Windows does not)
cmd$ = CHR$(34) + COMMAND$(0) + CHR$(34) + " serve"
IF INSTR(_OS$, "[WINDOWS]") = 0 THEN cmd$ = cmd$ + " >/dev/null 2>&1"
SHELL _DONTWAIT cmd$
' the view needs a moment to start
t# = TIMER(.001)
DO
    a& = Ws_Connect("ws://127.0.0.1:18414/_vn/ws", "", 2000)
    IF a& THEN EXIT DO
    _DELAY 0.1
LOOP UNTIL ABS(TIMER(.001) - t#) > 20
IF a& = 0 THEN PRINT "no view: "; LastError: SYSTEM 1
Show "a opens", 1, a&
b& = Ws_Connect("ws://127.0.0.1:18414/_vn/ws", "", 5000)
Show "b opens", 2, b&

Ws_Send a&, "e=b%3AAdd&k=click&v="
Show "a clicks Add", 1, a&
Show "b sees it", 2, b&

Ws_Send b&, "e=" + UrlEncode("i:Name") + "&k=set&v=" + UrlEncode("Bo ไทย & co")
Show "b types a name", 2, b&
Show "a sees it", 1, a&

Ws_Send a&, "e=b%3ABump&k=click&v="
Show "a clicks Bump", 1, a&
Show "b sees the click", 2, b&
Show "a gets the ViewUpdate", 1, a&
Show "b gets the ViewUpdate", 2, b&

Ws_Send a&, "e=&k=tick&v="
Show "a asks for a refresh", 1, a&
Show "b gets nothing", 2, b&

PRINT "== a POST of the event: "; HttpPost$("e=b%3AAdd&k=click&v=")
Show "a sees it", 1, a&
Show "b sees it", 2, b&

Ws_Send a&, "hello"
Show "a sends what is not an event", 1, a&

c& = Ws_Connect("ws://127.0.0.1:18414/echo", "", 5000)
Ws_Send c&, "hi"
PRINT "== a socket of the program's own: "; Take$(c&, 5000)
Ws_Close c&

Ws_Send a&, "e=" + UrlEncode("b:Refresh on") + "&k=click&v="
Show "a turns the refresh on", 1, a&
Show "b sees it", 2, b&
n = 0
t# = TIMER(.001)
DO WHILE ABS(TIMER(.001) - t#) < 1.5
    IF Ws_Wait(b&, 100) THEN m$ = Ws_Receive(b&): IF LEFT$(m$, 2) = "p" + CHR$(10) THEN n = n + 1
LOOP
PRINT "== refreshes pushed to b in 1.5 s: "; _IIF(n >= 3, "3 or more", "too few:" + STR$(n))
Ws_Send a&, "e=" + UrlEncode("b:Refresh off") + "&k=click&v="
DO
    m$ = Take$(a&, 5000)
LOOP UNTIL LEFT$(m$, 2) <> "p" + CHR$(10)
PRINT "== a turns the refresh off: "; LEFT$(m$, 1)
_DELAY 0.5
DO WHILE Ws_Pending(a&): m$ = Ws_Receive(a&): LOOP
DO WHILE Ws_Pending(b&): m$ = Ws_Receive(b&): LOOP
PRINT "== then quiet:"; Ws_Wait(a&, 700) = 0; Ws_Wait(b&, 10) = 0
prev(1) = Body$(m$): prev(2) = prev(1)

Ws_Close b&
_DELAY 0.5
Ws_Send a&, "e=b%3AAdd&k=click&v="
Show "b has gone; a clicks Add", 1, a&

Ws_Send a&, "e=b%3AStop&k=click&v="
Show "a clicks Stop", 1, a&
t# = TIMER(.001)
DO WHILE Ws_Connected(a&) AND ABS(TIMER(.001) - t#) < 10
    _DELAY 0.05
LOOP
PRINT "== a closed:"; Ws_CloseCode(a&)
Ws_Close a&

' what the view printed
t# = TIMER(.001)
DO
    lg$ = ReadLog$
    IF INSTR(lg$, "[end]") THEN EXIT DO
    _DELAY 0.1
LOOP UNTIL ABS(TIMER(.001) - t#) > 10
PRINT "== the view printed:"
PRINT lg$;
SYSTEM

' The next message of connection c, waiting up to ms milliseconds.
FUNCTION Take$ (c AS LONG, ms AS LONG)
    IF Ws_Wait(c, ms) = 0 THEN Take$ = "(nothing)": EXIT FUNCTION
    Take$ = Ws_Receive(c)
END FUNCTION

' The HTML of a message of the view (after "r" or "p" and a line end).
FUNCTION Body$ (m AS STRING)
    Body$ = MID$(m, 3)
END FUNCTION

' Prints the next message of page p: its kind, then the lines of the HTML
' that the message before did not have.
SUB Show (what AS STRING, p AS LONG, c AS LONG)
    DIM m AS STRING, b AS STRING, i AS LONG, j AS LONG, ln AS STRING
    IF INSTR(what, "nothing") THEN
        PRINT "== " + what + ": "; _IIF(Ws_Wait(c, 400) = 0, "yes", "no")
        EXIT SUB
    END IF
    m = Take$(c, 5000)
    PRINT "== " + what + ": "; LEFT$(m, 1)
    b = Body$(m)
    i = 1
    DO WHILE i <= LEN(b)
        j = INSTR(i, b, CHR$(10)): IF j = 0 THEN j = LEN(b) + 1
        ln = MID$(b, i, j - i)
        IF ln <> "" AND INSTR(CHR$(10) + prev(p) + CHR$(10), CHR$(10) + ln + CHR$(10)) = 0 THEN PRINT "+ " + ln
        i = j + 1
    LOOP
    prev(p) = b
END SUB

' An event sent as a POST, the way the page does without a socket: the
' status line of the answer.
FUNCTION HttpPost$ (form AS STRING)
    DIM h AS LONG, req AS STRING, got AS STRING, a AS STRING, t AS DOUBLE, crlf AS STRING
    crlf = CHR$(13) + CHR$(10)
    req = "POST /_vn/event HTTP/1.1" + crlf + "Host: test" + crlf + "Content-Type: application/x-www-form-urlencoded" + crlf
    req = req + "Content-Length: " + LTRIM$(STR$(LEN(form))) + crlf + crlf + form
    h = _OPENCLIENT("TCP/IP:18414:127.0.0.1")
    IF h = 0 THEN HttpPost$ = "cannot connect": EXIT FUNCTION
    PUT #h, , req
    t = TIMER(.001)
    DO
        GET #h, , a: got = got + a
        IF _CONNECTED(h) = 0 THEN GET #h, , a: got = got + a: EXIT DO
        _DELAY 0.01
    LOOP UNTIL ABS(TIMER(.001) - t) > 5
    CLOSE h
    HttpPost$ = LEFT$(got, INSTR(got + CHR$(13), CHR$(13)) - 1)
END FUNCTION

FUNCTION ReadLog$
    DIM f AS LONG, s AS STRING
    IF NOT _FILEEXISTS("serve.log") THEN EXIT FUNCTION
    f = FREEFILE
    OPEN "serve.log" FOR BINARY AS #f
    s = SPACE$(LOF(f))
    GET #f, , s
    CLOSE #f
    ReadLog$ = s
END FUNCTION

' The view: two pages, a socket route of its own, ViewUpdate and ViewRefresh.
SUB Serve
    DIM t AS DOUBLE, count AS LONG, who AS STRING, bump AS LONG, bumped AS LONG, stopping AS LONG
    ViewApp "Sockets", 18414, 0
    WebSocketRoute "/echo"
    t = TIMER(.001)
    DO
        IF ViewPoll THEN
            IF NOT ViewTurn THEN
                IF SocketMessage("/echo") THEN SocketSend SocketId, "echo " + SocketText
            END IF
            IF ViewButton("Add") THEN count = count + 1: ViewToast "added", "ok"
            ViewText "count" + STR$(count)
            who = ViewInput("Name", who): IF ViewChanged THEN Note "[name " + who + "]"
            IF ViewButton("Bump") THEN bump = -1
            ViewText "bumped" + STR$(bumped)
            IF ViewButton("Refresh on") THEN ViewRefresh 0.2
            IF ViewButton("Refresh off") THEN ViewRefresh 0
            ViewText "pages" + STR$(ViewPages)
            IF ViewButton("Stop") THEN Note "[stop]": stopping = -1: ViewStop
        ELSEIF stopping THEN
            EXIT DO
        ELSE
            ' work done between turns: the pages see it with ViewUpdate
            IF bump THEN bump = 0: bumped = bumped + 1: ViewUpdate
            IF ABS(TIMER(.001) - t) > 60 THEN Note "[too long]": ViewClose: EXIT DO
            _DELAY 0.002
        END IF
    LOOP
    Note "[open after stop:" + STR$(ViewOpen) + "]"
    Note "[end]"
END SUB

' A line in serve.log.
SUB Note (text AS STRING)
    DIM f AS LONG
    f = FREEFILE
    OPEN "serve.log" FOR APPEND AS #f
    PRINT #f, text + CHR$(10); ' LF on every system
    CLOSE #f
END SUB
