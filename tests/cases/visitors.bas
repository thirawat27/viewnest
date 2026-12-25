' Values of each visitor, and what the open pages of different visitors and
' addresses are sent: raw WebSockets, so all of it is one program.
'$IMPORT:'viewnest'
$CONSOLE:ONLY
'$INCLUDE:'client.bi'
DIM SHARED sock(1 TO 5) AS LONG, buf(1 TO 5) AS STRING, count AS LONG, mine AS LONG
DIM SHARED ann AS STRING, bob AS STRING, turns AS LONG
ViewApp "Visitors", 18420, 0
ViewAddPage "/other", "Other"

' without ViewGet or ViewSet no cookie is set, and one turn draws for all
AskGet "/": Wait1
PRINT "cookie before: "; _IIF(AnswerHeader$("set-cookie") = "", "none", "one")
Join 1, "/", "": Join 2, "/", "": Settle
turns = 0: Press 1, "b:Add": Settle
PRINT "two pages that show the same, turns that draw:"; turns: Shown 1: Shown 2
Join 3, "/other", "": Settle
turns = 0: Press 1, "b:Add": Settle
PRINT "and one with another address:"; turns: Shown 1: Shown 2: Shown 3

' from here on everybody has a name of their own
mine = -1
AskGet "/": Wait1
ann = NewCookie$
AskGet "/": Wait1
bob = NewCookie$
PRINT "two visitors:"; LEN(ann); LEN(bob); ann <> bob; " "; MID$(AnswerHeader$("set-cookie"), INSTR(AnswerHeader$("set-cookie"), "; "))
AskWith "GET", "/", "Cookie: vn_visitor=" + ann + CHR$(13) + CHR$(10), "": Wait1
PRINT "ann again: "; _IIF(AnswerHeader$("set-cookie") = "", "no new cookie", "a new cookie")
AskWith "GET", "/", "Cookie: vn_visitor=../../not a name" + CHR$(13) + CHR$(10), "": Wait1
PRINT "a cookie that is not ours: "; _IIF(NewCookie$ <> "", "a new one", "taken")
Join 4, "/", ann: Join 5, "/", bob: Settle
AskFrom "/", ann, "i:Name", "set", "Ann อ้อม": Wait1
AskFrom "/", bob, "i:Name", "set", "Bob": Wait1
Settle
PRINT "the pages show:": Shown 4: Shown 5
turns = 0: Press 4, "b:Add": Settle
PRINT "a click of ann:"; turns; "turns": Shown 4: Shown 5
AskFrom "/", ann, "b:Clear", "click", "": Wait1: Settle
PRINT "ann clears hers:": Shown 4: Shown 5
CLOSE sock(4): sock(4) = 0: Settle
ViewUpdate: Settle
PRINT "ann has gone:": Shown 5
Press 5, "b:Add": Settle: Shown 5
PRINT "pages:"; ViewPages
ViewClose
SYSTEM

' The view.
SUB Turn
    DIM n AS STRING
    IF NOT ViewPoll THEN EXIT SUB
    IF NOT ViewTurn THEN EXIT SUB
    IF ViewButton("Add") THEN count = count + 1
    n = "nobody"
    IF mine THEN
        n = ViewInput("Name", ViewGet("name", "nobody"))
        ViewSet "name", n
        ViewSet "empty", ""
        IF ViewButton("Clear") THEN ViewSet "name", "cleared"
        n = ViewGet("name") + ViewGet("empty", "?") + ViewGet("never", "!")
    END IF
    turns = turns + 1
    ViewText "count" + STR$(count) + " for " + n + " at " + ViewPath
END SUB

SUB Wait1
    DO
        Turn
    LOOP UNTIL Arrived
END SUB

' Runs until nothing has come for a while.
SUB Settle
    DIM t AS DOUBLE, i AS LONG, a AS STRING
    t = TIMER(.001)
    DO
        Turn
        FOR i = 1 TO 5
            IF sock(i) THEN
                IF _CONNECTED(sock(i)) THEN GET #sock(i), , a: IF LEN(a) THEN buf(i) = buf(i) + a: t = TIMER(.001)
            END IF
        NEXT
        _DELAY .001
    LOOP UNTIL ABS(TIMER(.001) - t) > .4
END SUB

SUB Join (i AS LONG, address AS STRING, who AS STRING)
    DIM a AS STRING, crlf AS STRING
    crlf = CHR$(13) + CHR$(10)
    sock(i) = _OPENCLIENT("TCP/IP:18420:127.0.0.1")
    a = "GET /_vn/ws?g=" + UrlEncode(address) + " HTTP/1.1" + crlf + "Host: t" + crlf + "Upgrade: websocket" + crlf + "Connection: Upgrade" + crlf + "Sec-WebSocket-Version: 13" + crlf + "Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==" + crlf
    IF who <> "" THEN a = a + "Cookie: vn_visitor=" + who + crlf
    a = a + crlf
    PUT #sock(i), , a
END SUB

' A click over socket i: one masked frame (the mask is 0).
SUB Press (i AS LONG, id AS STRING)
    DIM a AS STRING
    a = "e=" + UrlEncode(id) + "&k=click&v="
    a = CHR$(129) + CHR$(128 + LEN(a)) + STRING$(4, 0) + a
    buf(i) = ""
    PUT #sock(i), , a
END SUB

' The last text page i was sent.
SUB Shown (i AS LONG)
    DIM p AS LONG
    p = _INSTRREV(buf(i), "<p>count")
    IF p = 0 THEN PRINT "  page"; i; "nothing" ELSE PRINT "  page"; i; MID$(buf(i), p + 3, INSTR(p, buf(i), "</p>") - p - 3)
END SUB

FUNCTION NewCookie$
    DIM s AS STRING
    s = AnswerHeader$("set-cookie")
    IF LEFT$(s, 11) = "vn_visitor=" THEN NewCookie$ = MID$(s, 12, INSTR(s, ";") - 12) ELSE NewCookie$ = ""
END FUNCTION
'$INCLUDE:'client.bm'
