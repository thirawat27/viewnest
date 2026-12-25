' What the script of the page is sent: only what differs from the drawing it has.
' Socket 1 asks for that (d=1), socket 2 gets all of the HTML; what socket 1 puts
' together has to be the same every time.
'$IMPORT:'viewnest'
$CONSOLE:ONLY
'$INCLUDE:'client.bi'
DIM SHARED sock(1 TO 2) AS LONG, buf(1 TO 2) AS STRING, frames(1 TO 2) AS LONG
DIM SHARED drawn AS STRING, lens(1 TO 500) AS LONG, parts AS LONG, whole AS STRING, wire AS LONG
DIM SHARED count AS LONG, extra AS LONG, note AS STRING, note2 AS STRING, back AS LONG, cells(1 TO 200, 1 TO 2) AS STRING
FOR i = 1 TO 200: cells(i, 1) = "แถว" + STR$(i): cells(i, 2) = STR$(i * 3): NEXT
ViewApp "Differences", 18431, 0
Join 1, "&d=1": Join 2, "": Settle
Check "the first drawing"
Press "b:Add", "click", "": Check "a number"
Press "i:Note", "set", "สวัสดี <ครับ>": Check "a text"
Press "b:More", "click", "": Check "a part more"
Press "b:More", "click", "": Check "and another"
Press "b:Less", "click", "": Check "one less"
cells(3, 2) = "changed": cells(190, 1) = "ใหม่": ViewUpdate: Settle: Check "two cells of a long table"
Press "b:Nothing", "click", "": Check "nothing changed, asked for"
frames(1) = 0: frames(2) = 0: ViewUpdate: Settle
PRINT "nothing changed, pushed:"; frames(1); frames(2)
back = -1: ViewUpdate: Settle: Check "other parts, as many"
extra = 0: ViewColor "accent", "teal": ViewUpdate: Settle: Check "a part at the start"
Press "b:Toast", "click", "": Check "a toast"
ViewClose
SYSTEM

' The view.
SUB Turn
    DIM i AS LONG
    IF NOT ViewPoll THEN EXIT SUB
    IF ViewButton("Add") THEN count = count + 1
    ViewText "count" + STR$(count)
    note = ViewInput("Note", note)
    ViewRow
    note2 = ViewTextArea("Long", note2)
    IF ViewButton("More") THEN extra = extra + 1
    IF ViewButton("Less") THEN extra = extra - 1
    ViewEnd
    FOR i = 1 TO extra: ViewAlert "part" + STR$(i): NEXT
    row = ViewTable("Name|N", cells(), 200, row)
    IF back THEN ViewHtml "<p>one": ViewHtml "two</p>" ELSE ViewDivider: ViewNote "two"
    dummy = ViewButton("Nothing")
    IF ViewButton("Toast") THEN ViewToast "Hello"
    ViewText "count again" + STR$(count)
END SUB

SUB Check (what AS STRING)
    PRINT what; ": "; _IIF(drawn = whole AND whole <> "", "the same", "NOT THE SAME"); ", "; _IIF(wire < 300, "few bytes", "many bytes")
END SUB

' Runs until nothing has come for a while, and reads the frames.
SUB Settle
    DIM t AS DOUBLE, i AS LONG, a AS STRING
    t = TIMER(.001)
    DO
        Turn
        FOR i = 1 TO 2
            GET #sock(i), , a
            IF LEN(a) THEN buf(i) = buf(i) + a: t = TIMER(.001)
        NEXT
        _DELAY .001
    LOOP UNTIL ABS(TIMER(.001) - t) > .4
    FOR i = 1 TO 2
        ' what came before the first frame is the answer of the server
        IF LEFT$(buf(i), 5) = "HTTP/" THEN buf(i) = MID$(buf(i), INSTR(buf(i), CHR$(13) + CHR$(10) + CHR$(13) + CHR$(10)) + 4)
        DO WHILE LEN(buf(i)) > 1
            a = NextFrame$(buf(i)): frames(i) = frames(i) + 1
            IF i = 1 THEN Take a ELSE whole = NoToast$(MID$(a, 3))
        LOOP
    NEXT
END SUB

FUNCTION NextFrame$ (b AS STRING)
    DIM n AS LONG, h AS LONG, k AS LONG
    n = ASC(b, 2): h = 2
    IF n = 126 THEN n = ASC(b, 3) * 256& + ASC(b, 4): h = 4
    IF n = 127 THEN
        n = 0: h = 10
        FOR k = 7 TO 10: n = n * 256 + ASC(b, k): NEXT
    END IF
    NextFrame$ = MID$(b, h + 1, n)
    b = MID$(b, h + n + 1)
END FUNCTION

FUNCTION NoToast$ (h AS STRING)
    DIM p AS LONG
    p = INSTR(h, "<div class='vn-toast")
    IF p THEN NoToast$ = LEFT$(h, p - 1) ELSE NoToast$ = h
END FUNCTION

' Puts a message together with the drawing before, as the script of the page does.
SUB Take (m AS STRING)
    DIM head AS STRING, at AS LONG, p AS LONG, q AS LONG, i AS LONG, o AS LONG, k AS LONG, made AS STRING
    DIM n AS LONG, was AS LONG, now AS LONG, now0 AS LONG
    DIM fresh(1 TO 500) AS LONG, v(1 TO 500) AS LONG
    wire = LEN(m)
    at = INSTR(m, CHR$(10)): head = LEFT$(m, at - 1): at = at + 1
    IF MID$(head, 2, 1) = "0" THEN drawn = "": parts = 0
    IF LEN(head) = 2 THEN EXIT SUB
    o = 1: i = 1: p = 4
    DO WHILE p <= LEN(head)
        q = INSTR(p, head, "|"): IF q = 0 THEN q = LEN(head) + 1
        k = Numbers(MID$(head, p, q - p), v()): p = q + 1
        FOR i = i TO i + v(1) - 1
            n = n + 1: fresh(n) = lens(i): made = made + MID$(drawn, o, lens(i)): o = o + lens(i)
        NEXT
        was = 0: now = 0
        FOR i = i TO i + v(2) - 1: was = was + lens(i): NEXT
        FOR j = 5 TO k: n = n + 1: fresh(n) = v(j): now = now + v(j): NEXT
        now0 = now - v(3) - v(4)
        made = made + MID$(drawn, o, v(3)) + MID$(m, at, now0) + MID$(drawn, o + was - v(4), v(4))
        at = at + now0: o = o + was
    LOOP
    made = made + MID$(drawn, o)
    FOR i = i TO parts: n = n + 1: fresh(n) = lens(i): NEXT
    drawn = made: parts = n
    FOR i = 1 TO n: lens(i) = fresh(i): NEXT
END SUB

' "1,2,3" into v(); how many.
FUNCTION Numbers& (list AS STRING, v() AS LONG)
    DIM p AS LONG, q AS LONG, n AS LONG
    p = 1
    DO WHILE p <= LEN(list)
        q = INSTR(p, list, ","): IF q = 0 THEN q = LEN(list) + 1
        n = n + 1: v(n) = VAL(MID$(list, p, q - p)): p = q + 1
    LOOP
    Numbers& = n
END FUNCTION

SUB Join (i AS LONG, more AS STRING)
    DIM a AS STRING, crlf AS STRING
    crlf = CHR$(13) + CHR$(10)
    sock(i) = _OPENCLIENT("TCP/IP:18431:127.0.0.1")
    a = "GET /_vn/ws?g=/" + more + " HTTP/1.1" + crlf + "Host: t" + crlf + "Upgrade: websocket" + crlf + "Connection: Upgrade" + crlf + "Sec-WebSocket-Version: 13" + crlf + "Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==" + crlf + crlf
    PUT #sock(i), , a
END SUB

' An event over socket 1: one masked frame (the mask is 0).
SUB Press (id AS STRING, kind AS STRING, value AS STRING)
    DIM a AS STRING
    a = "e=" + UrlEncode(id) + "&k=" + kind + "&v=" + UrlEncode(value)
    a = CHR$(129) + CHR$(128 + LEN(a)) + STRING$(4, 0) + a
    PUT #sock(1), , a
    Settle
END SUB
'$INCLUDE:'client.bm'
