'===============================================================================
' viewnest ('$IMPORT:'viewnest')
'===============================================================================
' Apps whose screen is a web page and whose logic is BASIC:
'
'   '$IMPORT:'viewnest'
'   $CONSOLE:ONLY
'   ViewApp "Hello"
'   DO WHILE ViewOpen
'       who$ = ViewInput("Name", who$)
'       IF ViewButton("Greet") THEN ViewToast "Hello, " + who$ + "!"
'   LOOP
'
' ViewApp starts a webnest server and opens the browser. The loop says what is
' on the page, the way a formkit loop says what is in a window: a widget
' gives back its value, changed or not. A click or a change in the browser
' is sent to the program over a WebSocket, the loop runs, and every page
' that is open shows the new state. There is no HTML, JavaScript or event
' handler to write.
'
' Written in QBNex BASIC only, on top of webnest. Text is UTF-8.
'
' Names that start with vn are the module's own and may change.
'===============================================================================

'$IMPORT:'webnest'

' the view
DIM SHARED vngOpen AS LONG, vngStopping AS LONG, vngPort AS LONG, vngTitle AS STRING
DIM SHARED vngTheme AS STRING, vngRefresh AS DOUBLE, vngWidth AS LONG

' the turn of the loop: 0 a request that is not the view's, 1 the turn that
' takes an event (draws nothing), 2 the turn that draws the page
DIM SHARED vngPhase AS LONG, vngFull AS LONG, vngHtml AS STRING, vngToasts AS STRING
DIM SHARED vngEvId AS STRING, vngEvKind AS STRING, vngEvVal AS STRING
DIM SHARED vngUsed AS STRING, vngTwice AS STRING, vngSeq AS LONG, vngNextId AS STRING
DIM SHARED vngChanged AS LONG, vngEntered AS LONG
DIM SHARED vngDepth AS LONG, vngCloser(1 TO 32) AS STRING
DIM SHARED vngTurns AS LONG

' where the drawn page goes: 0 the answer to a request, 1 the socket of the
' event (and, when vngShare, the other pages), 2 only the socket vngTarget,
' 3 every page. vngSocks holds the ids of the open pages: "3,5,"
DIM SHARED vngMode AS LONG, vngTarget AS LONG, vngShare AS LONG, vngSocks AS STRING
DIM SHARED vngUpdate AS LONG, vngLastDraw AS DOUBLE

vngTheme = "light"
vngWidth = 760

'-------------------------------------------------------------------------------
' The view
'-------------------------------------------------------------------------------

' Starts the view on port and opens it in the browser. openBrowser 0 (or the
' environment variable VIEWNEST_NO_BROWSER=1) only prints the address.
SUB ViewApp (title AS STRING, OPTIONAL port AS LONG = 8080, OPTIONAL openBrowser AS LONG = -1)
    WebQuiet
    Web port
    WebSocketRoute "/_vn/ws"
    vngOpen = -1: vngStopping = 0: vngPort = port: vngTitle = title: vngPhase = 0
    vngSocks = "": vngUpdate = 0: vngLastDraw = TIMER(.001)
    PRINT "viewnest: " + ViewUrl$
    IF openBrowser AND ENVIRON$("VIEWNEST_NO_BROWSER") = "" THEN vnOpenBrowser ViewUrl$
END SUB

' Waits for the next turn: -1 when the loop has to run, 0 after ViewStop.
'   DO WHILE ViewOpen ... LOOP
FUNCTION ViewOpen%
    DO
        IF ViewPoll THEN ViewOpen% = -1: EXIT FUNCTION
        IF NOT vngOpen THEN ViewOpen% = 0: EXIT FUNCTION
        _DELAY 0.002
    LOOP
END FUNCTION

' Like ViewOpen but never waits: -1 when the loop has to run now, else 0.
FUNCTION ViewPoll%
    DIM m AS STRING
    ViewPoll% = 0
    vnFinish
    IF vngPhase = 1 THEN ' the event is taken: now the turn that draws
        vngPhase = 2: vngUpdate = 0: vnBegin
        vngEvId = "": vngEvKind = "": vngEvVal = ""
        ViewPoll% = -1: EXIT FUNCTION
    END IF
    vngPhase = 0
    IF NOT vngOpen THEN EXIT FUNCTION
    vngEvId = "": vngEvKind = "": vngEvVal = ""
    vngFull = 0: vngMode = 0: vngShare = 0: vngTarget = 0
    ' ViewUpdate or ViewRefresh: a turn drawn for every open page. One asked for
    ' while a page is drawn counts too, so at most about 30 a second: a loop that
    ' always asks leaves time for the requests
    IF vngSocks <> "" AND NOT vngStopping THEN
        IF (vngUpdate AND vnSince# >= .03) OR (vngRefresh > 0 AND vnSince# >= vngRefresh) THEN
            vngPhase = 2: vngMode = 3: vngUpdate = 0: vnBegin
            ViewPoll% = -1: EXIT FUNCTION
        END IF
    END IF
    IF NOT WebPoll THEN
        IF vngStopping THEN vngOpen = 0: vngStopping = 0: vngSocks = ""
        EXIT FUNCTION
    END IF
    IF SocketOpened("/_vn/ws") THEN
        ' a page (new, or back after its socket dropped) gets the view as it is now
        vnAddSock SocketId
        vngPhase = 2: vngMode = 2: vngTarget = SocketId
    ELSEIF SocketMessage("/_vn/ws") THEN
        m = SocketText
        vngMode = 1: vngTarget = SocketId
        vnTakeEvent vnField$(m, "e"), vnField$(m, "k"), vnField$(m, "v")
    ELSEIF SocketClosed("/_vn/ws") THEN
        vnDropSock SocketId
        EXIT FUNCTION
    ELSEIF Route("GET", "/") THEN
        vngPhase = 2: vngFull = -1
    ELSEIF Route("POST", "/_vn/event") THEN
        ' a page of another site in the same browser can send this too, and
        ' must not click here (webnest checks a WebSocket the same way)
        IF NOT vnOwnPage THEN ReplyStatus 403: EXIT FUNCTION
        vnTakeEvent FormField("e"), FormField("k"), FormField("v")
    END IF
    IF vngPhase THEN vnBegin
    ViewPoll% = -1
END FUNCTION

' -1 when this turn of the loop is for the page; 0 when it is another
' request, for the Routes of webnest that a view program may also have.
FUNCTION ViewTurn%
    ViewTurn% = (vngPhase > 0)
END FUNCTION

' Ends the view after this turn: ViewOpen gives 0.
SUB ViewStop
    vngStopping = -1
    WebStop
END SUB

' Closes the view at once.
SUB ViewClose
    WebClose
    vngOpen = 0: vngPhase = 0: vngSocks = ""
END SUB

' Draws the view again for every open page as soon as the loop runs, for
' values the program changed by itself (work done between turns of a
' ViewPoll loop, a download that moved on). A page needs no click to see it.
SUB ViewUpdate
    vngUpdate = -1
END SUB

' How many pages are open (connected over their WebSocket).
FUNCTION ViewPages&
    ViewPages& = SocketCount("/_vn/ws")
END FUNCTION

' The address of the view: http://localhost:8080/
FUNCTION ViewUrl$
    ViewUrl$ = "http://localhost:" + LTRIM$(STR$(vngPort)) + "/"
END FUNCTION

' The title of the browser tab.
SUB ViewTitle (title AS STRING)
    vngTitle = title
END SUB

' "light" (the default) or "dark".
SUB ViewTheme (theme AS STRING)
    vngTheme = LCASE$(theme)
END SUB

' The widest the page gets, in pixels (default 760).
SUB ViewWidth (pixels AS LONG)
    vngWidth = pixels
END SUB

' A new turn every so many seconds while nothing else draws the view, sent
' to every open page, for values that change by themselves (a clock, a
' progress bar). 0 stops it.
SUB ViewRefresh (seconds AS DOUBLE)
    vngRefresh = seconds
END SUB

' How many turns the loop has run (both kinds).
FUNCTION ViewTurns&
    ViewTurns& = vngTurns
END FUNCTION

'-------------------------------------------------------------------------------
' Text
'-------------------------------------------------------------------------------

' A heading; level 1 is the largest (default 2).
SUB ViewHeading (text AS STRING, OPTIONAL level AS LONG = 2)
    DIM h AS STRING
    IF level < 1 OR level > 6 THEN h = "h2" ELSE h = "h" + LTRIM$(STR$(level))
    vnPut "<" + h + ">" + HtmlText(text) + "</" + h + ">"
END SUB

' A paragraph of text.
SUB ViewText (text AS STRING)
    vnPut "<p>" + HtmlText(text) + "</p>"
END SUB

' Small grey text.
SUB ViewNote (text AS STRING)
    vnPut "<p class='vn-note'>" + HtmlText(text) + "</p>"
END SUB

' A link to url (opens in a new tab when it leaves the view).
SUB ViewLink (text AS STRING, url AS STRING)
    vnPut "<p><a href='" + HtmlText(url) + "' target='_blank' rel='noopener'>" + HtmlText(text) + "</a></p>"
END SUB

' A box with a message: kind "info" (default), "ok", "warn" or "error".
SUB ViewAlert (text AS STRING, OPTIONAL kind AS STRING = "info")
    vnPut "<div class='vn-alert vn-" + vnKind$(kind) + "'>" + HtmlText(text) + "</div>"
END SUB

' A message that shows for a few seconds in the corner: kind "info"
' (default), "ok", "warn" or "error".
SUB ViewToast (text AS STRING, OPTIONAL kind AS STRING = "info")
    IF vngPhase = 0 THEN EXIT SUB
    vngToasts = vngToasts + "<div class='vn-toast vn-" + vnKind$(kind) + "'>" + HtmlText(text) + "</div>"
END SUB

' A line across the page.
SUB ViewDivider
    vnPut "<hr>"
END SUB

' HTML of your own, put in as it is. Escape text in it with HtmlText.
SUB ViewHtml (html AS STRING)
    vnPut html
END SUB

'-------------------------------------------------------------------------------
' Widgets
'-------------------------------------------------------------------------------

' A button: -1 in the turn after it was clicked. style "primary", "danger"
' or "" (default).
FUNCTION ViewButton% (caption AS STRING, OPTIONAL style AS STRING = "")
    DIM id AS STRING, hit AS LONG, c AS STRING
    id = vnId$("b", caption)
    hit = vnHit(id, "click")
    c = "vn-btn"
    IF style <> "" THEN c = c + " vn-" + vnKind$(style)
    vnPut "<button class='" + c + "' id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='click'>" + HtmlText(caption) + "</button>"
    vngChanged = hit: vngEntered = 0
    ViewButton% = hit
END FUNCTION

' A line of text. kind: "text" (default), "password", "number", "email",
' "date", "time", "search", "tel", "url" or "color". The value comes back as
' the user typed it.
FUNCTION ViewInput$ (caption AS STRING, value AS STRING, OPTIONAL kind AS STRING = "text")
    DIM id AS STRING, v AS STRING
    id = vnId$("i", caption)
    v = vnTake$(id, value)
    vnPut "<label class='vn-field'><span>" + HtmlText(caption) + "</span><input type='" + HtmlText(LCASE$(kind)) + "' id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='set' value='" + HtmlText(v) + "'></label>"
    ViewInput$ = v
END FUNCTION

' Several lines of text.
FUNCTION ViewTextArea$ (caption AS STRING, value AS STRING, OPTIONAL rows AS LONG = 4)
    DIM id AS STRING, v AS STRING
    id = vnId$("t", caption)
    v = vnTake$(id, value)
    vnPut "<label class='vn-field'><span>" + HtmlText(caption) + "</span><textarea rows='" + LTRIM$(STR$(rows)) + "' id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='set'>" + HtmlText(v) + "</textarea></label>"
    ViewTextArea$ = v
END FUNCTION

' A box to tick: -1 or 0.
FUNCTION ViewCheck% (caption AS STRING, ticked AS LONG)
    DIM id AS STRING, v AS LONG, c AS STRING
    id = vnId$("c", caption)
    v = ticked <> 0
    IF vnHit(id, "set") THEN v = (vngEvVal = "1")
    vngChanged = (v <> (ticked <> 0)): vngEntered = 0
    IF v THEN c = " checked"
    vnPut "<label class='vn-check'><input type='checkbox' id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='set'" + c + "><span>" + HtmlText(caption) + "</span></label>"
    ViewCheck% = v
END FUNCTION

' A list that opens, of choices separated by |: the number of the chosen one
' (1 is the first, 0 none).
FUNCTION ViewSelect% (caption AS STRING, choices AS STRING, chosen AS LONG)
    DIM id AS STRING, v AS LONG, s AS STRING, i AS LONG, n AS LONG
    id = vnId$("s", caption)
    n = vnCount(choices)
    v = vnChoice(id, chosen, n)
    s = "<label class='vn-field'><span>" + HtmlText(caption) + "</span><select id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='set'>"
    IF v < 1 OR v > n THEN s = s + "<option value='0' selected disabled></option>"
    FOR i = 1 TO n
        s = s + "<option value='" + LTRIM$(STR$(i)) + "'"
        IF i = v THEN s = s + " selected"
        s = s + ">" + HtmlText(vnPart$(choices, i)) + "</option>"
    NEXT
    vnPut s + "</select></label>"
    ViewSelect% = v
END FUNCTION

' One choice of several, separated by |, all shown: the number of the chosen
' one (1 is the first, 0 none).
FUNCTION ViewRadio% (caption AS STRING, choices AS STRING, chosen AS LONG)
    DIM id AS STRING, v AS LONG, s AS STRING, i AS LONG, n AS LONG, grp AS STRING
    id = vnId$("r", caption)
    n = vnCount(choices)
    v = vnChoice(id, chosen, n)
    grp = vnHid$
    s = "<fieldset class='vn-radio'><legend>" + HtmlText(caption) + "</legend>"
    FOR i = 1 TO n
        s = s + "<label><input type='radio' name='" + grp + "' id='" + grp + "-" + LTRIM$(STR$(i)) + "' value='" + LTRIM$(STR$(i)) + "' data-id='" + HtmlText(id) + "' data-k='set'"
        IF i = v THEN s = s + " checked"
        s = s + "><span>" + HtmlText(vnPart$(choices, i)) + "</span></label>"
    NEXT
    vnPut s + "</fieldset>"
    ViewRadio% = v
END FUNCTION

' A handle to drag from low to high, in steps of stepBy.
FUNCTION ViewSlider# (caption AS STRING, value AS DOUBLE, low AS DOUBLE, high AS DOUBLE, OPTIONAL stepBy AS DOUBLE = 1)
    DIM id AS STRING, v AS DOUBLE
    id = vnId$("l", caption)
    v = value
    IF vnHit(id, "set") THEN
        IF vnIsNumber(vngEvVal) THEN v = VAL(vngEvVal)
    END IF
    IF v < low THEN v = low
    IF v > high THEN v = high
    vngChanged = (v <> value): vngEntered = 0
    vnPut "<label class='vn-field'><span>" + HtmlText(caption) + " <output>" + vnNum$(v) + "</output></span><input type='range' id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='set' min='" + vnNum$(low) + "' max='" + vnNum$(high) + "' step='" + vnNum$(stepBy) + "' value='" + vnNum$(v) + "'></label>"
    ViewSlider# = v
END FUNCTION

' A bar that fills: fraction 0 to 1, or below 0 for busy without an end.
SUB ViewProgress (fraction AS DOUBLE, OPTIONAL text AS STRING = "")
    DIM f AS DOUBLE, s AS STRING
    IF fraction < 0 THEN
        s = "<div class='vn-progress vn-busy'><div></div>"
    ELSE
        f = fraction: IF f > 1 THEN f = 1
        s = "<div class='vn-progress'><div style='width:" + vnNum$(INT(f * 1000 + 0.5) / 10) + "%'></div>"
    END IF
    IF text <> "" THEN s = s + "<span>" + HtmlText(text) + "</span>"
    vnPut s + "</div>"
END SUB

' A table. headers are separated by | (a > at the end of one puts its column
' on the right: "Name|Price>"); cells(row, column) from cells(1, 1). A click
' chooses a row: the number of the chosen one (0 none).
FUNCTION ViewTable% (headers AS STRING, cells() AS STRING, rows AS LONG, chosen AS LONG)
    DIM id AS STRING, v AS LONG, s AS STRING, r AS LONG, c AS LONG, n AS LONG
    DIM h AS STRING, r0 AS LONG, c0 AS LONG, m AS LONG
    id = vnId$("g", headers)
    n = vnCount(headers)
    r0 = LBOUND(cells, 1): c0 = LBOUND(cells, 2)
    IF r0 = 0 THEN r0 = 1
    IF c0 = 0 THEN c0 = 1
    m = rows
    IF m > UBOUND(cells, 1) - r0 + 1 THEN m = UBOUND(cells, 1) - r0 + 1
    v = vnChoice(id, chosen, m)
    IF n > UBOUND(cells, 2) - c0 + 1 THEN n = UBOUND(cells, 2) - c0 + 1
    s = "<div class='vn-table'><table id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='row'><thead><tr>"
    FOR c = 1 TO n
        h = vnPart$(headers, c)
        IF RIGHT$(h, 1) = ">" THEN
            s = s + "<th class='vn-r'>" + HtmlText(LEFT$(h, LEN(h) - 1)) + "</th>"
        ELSE
            s = s + "<th>" + HtmlText(h) + "</th>"
        END IF
    NEXT
    s = s + "</tr></thead><tbody>"
    FOR r = 1 TO m
        s = s + "<tr data-row='" + LTRIM$(STR$(r)) + "'"
        IF r = v THEN s = s + " class='vn-sel'"
        s = s + ">"
        FOR c = 1 TO n
            IF RIGHT$(vnPart$(headers, c), 1) = ">" THEN s = s + "<td class='vn-r'>" ELSE s = s + "<td>"
            s = s + HtmlText(cells(r0 + r - 1, c0 + c - 1)) + "</td>"
        NEXT
        s = s + "</tr>"
    NEXT
    vnPut s + "</tbody></table></div>"
    ViewTable% = v
END FUNCTION

' A list of count items (from the first element of items, whatever its
' index): the number of the chosen one (1 is the first, 0 none).
FUNCTION ViewList% (items() AS STRING, count AS LONG, chosen AS LONG)
    DIM id AS STRING, v AS LONG, s AS STRING, i AS LONG, b AS LONG, n AS LONG
    b = LBOUND(items)
    n = count
    IF n > UBOUND(items) - b + 1 THEN n = UBOUND(items) - b + 1
    id = vnId$("v", "list")
    v = vnChoice(id, chosen, n)
    s = "<ul class='vn-list' id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='row'>"
    FOR i = 1 TO n
        s = s + "<li data-row='" + LTRIM$(STR$(i)) + "'"
        IF i = v THEN s = s + " class='vn-sel'"
        s = s + ">" + HtmlText(items(b + i - 1)) + "</li>"
    NEXT
    vnPut s + "</ul>"
    ViewList% = v
END FUNCTION

' -1 when the widget just drawn was changed in this turn (or its button
' clicked).
FUNCTION ViewChanged%
    ViewChanged% = vngChanged
END FUNCTION

' -1 when Enter was pressed in the ViewInput just drawn.
FUNCTION ViewEntered%
    ViewEntered% = vngEntered
END FUNCTION

' A name for the next widget, for two widgets with the same caption:
' ViewId "delete" + STR$(i).
SUB ViewId (key AS STRING)
    vngNextId = key
END SUB

'-------------------------------------------------------------------------------
' Layout
'-------------------------------------------------------------------------------

' The widgets until ViewEnd go side by side.
SUB ViewRow
    vnOpenBox "<div class='vn-row'>", "</div>"
END SUB

' A column inside a ViewRow, until ViewEnd.
SUB ViewColumn
    vnOpenBox "<div class='vn-col'>", "</div>"
END SUB

' A card with a title, until ViewEnd.
SUB ViewCard (title AS STRING)
    DIM s AS STRING
    s = "<section class='vn-card'>"
    IF title <> "" THEN s = s + "<h3>" + HtmlText(title) + "</h3>"
    vnOpenBox s, "</section>"
END SUB

' Ends the last ViewRow, ViewColumn or ViewCard.
SUB ViewEnd
    IF vngDepth = 0 THEN EXIT SUB
    vnPut vngCloser(vngDepth)
    vngDepth = vngDepth - 1
END SUB

'-------------------------------------------------------------------------------
' The module's own
'-------------------------------------------------------------------------------

' A new turn: nothing drawn yet.
SUB vnBegin
    vngHtml = "": vngUsed = CHR$(1): vngTwice = "": vngSeq = 0: vngDepth = 0: vngNextId = ""
    vngChanged = 0: vngEntered = 0
    vngTurns = vngTurns + 1
END SUB

' After the turn that drew the page: the answer.
' Over the socket a message is "r" (the answer to that page's own event) or
' "p" (pushed), a line end, then the HTML inside <main>.
SUB vnFinish
    DIM body AS STRING, toasts AS STRING, lf AS STRING
    IF vngPhase <> 2 THEN EXIT SUB
    DO WHILE vngDepth > 0
        ViewEnd
    LOOP
    lf = CHR$(10)
    body = "<div id='vn-meta' hidden data-title='" + HtmlText(vngTitle) + "' data-theme='" + HtmlText(vngTheme) + "' data-refresh='" + vnNum$(vngRefresh) + "' data-width='" + LTRIM$(STR$(vngWidth)) + "'></div>" + lf + vngHtml
    toasts = vngToasts: vngToasts = ""
    IF vngFull THEN
        SetHeader "Cache-Control", "no-store"
        ReplyHtml vnPage$(body + toasts)
    ELSE
        SELECT CASE vngMode
            CASE 0
                SetHeader "Cache-Control", "no-store"
                ReplyHtml body + toasts
                IF vngShare THEN vnSendAll "p" + lf + body, 0
            CASE 1
                SocketSend vngTarget, "r" + lf + body + toasts
                IF vngShare THEN vnSendAll "p" + lf + body, vngTarget
            CASE 2
                SocketSend vngTarget, "p" + lf + body + toasts
            CASE 3
                vnSendAll "p" + lf + body + toasts, 0
        END SELECT
        IF vngMode = 3 OR vngShare THEN vngLastDraw = TIMER(.001)
    END IF
    vngPhase = 0
END SUB

' An event of a page: a click, a change or Enter is taken in a turn of its
' own and the view drawn for every page; anything else (a refresh) is drawn.
SUB vnTakeEvent (id AS STRING, kind AS STRING, value AS STRING)
    vngEvId = id: vngEvKind = kind: vngEvVal = value
    IF kind = "click" OR kind = "set" OR kind = "enter" THEN
        vngPhase = 1: vngShare = -1
    ELSE
        vngPhase = 2
    END IF
END SUB

' A field of an event as a page sends it: e=...&k=...&v=...
FUNCTION vnField$ (msg AS STRING, fieldName AS STRING)
    DIM s AS STRING, p AS LONG, q AS LONG
    vnField$ = ""
    s = "&" + msg + "&"
    p = INSTR(s, "&" + fieldName + "=")
    IF p = 0 THEN EXIT FUNCTION
    p = p + LEN(fieldName) + 2
    q = INSTR(p, s, "&")
    vnField$ = UrlDecode(MID$(s, p, q - p))
END FUNCTION

SUB vnAddSock (id AS LONG)
    vngSocks = vngSocks + LTRIM$(STR$(id)) + ","
END SUB

SUB vnDropSock (id AS LONG)
    DIM p AS LONG, k AS STRING
    k = LTRIM$(STR$(id)) + ","
    p = INSTR("," + vngSocks, "," + k)
    IF p THEN vngSocks = LEFT$(vngSocks, p - 1) + MID$(vngSocks, p + LEN(k))
END SUB

' A message to every open page but the socket except (0 none).
SUB vnSendAll (msg AS STRING, except AS LONG)
    DIM p AS LONG, q AS LONG, id AS LONG
    p = 1
    DO WHILE p <= LEN(vngSocks)
        q = INSTR(p, vngSocks, ",")
        id = VAL(MID$(vngSocks, p, q - p))
        IF id <> except THEN SocketSend id, msg
        p = q + 1
    LOOP
END SUB

' Seconds since every page was last drawn.
FUNCTION vnSince#
    DIM d AS DOUBLE
    d = TIMER(.001) - vngLastDraw
    IF d < 0 THEN d = d + 86400
    vnSince# = d
END FUNCTION

SUB vnPut (html AS STRING)
    IF vngPhase = 2 THEN vngHtml = vngHtml + html + CHR$(10)
END SUB

SUB vnOpenBox (opener AS STRING, closer AS STRING)
    IF vngDepth >= 32 THEN EXIT SUB
    vnPut opener
    vngDepth = vngDepth + 1
    vngCloser(vngDepth) = closer
END SUB

' The name of a widget: its kind and caption, made unique in the turn.
' vngTwice has the last number given to every name used more than once (name,
' CHR$(2), 8 digits), so 2,000 buttons "Delete" do not count from 2 each.
FUNCTION vnId$ (kind AS STRING, caption AS STRING)
    DIM key AS STRING, k AS STRING, n AS LONG, p AS LONG
    IF vngNextId <> "" THEN key = kind + ":" + vngNextId ELSE key = kind + ":" + caption
    vngNextId = ""
    k = key
    IF INSTR(vngUsed, CHR$(1) + k + CHR$(1)) THEN
        p = INSTR(vngTwice, CHR$(1) + key + CHR$(2))
        IF p = 0 THEN p = LEN(vngTwice) + 1: vngTwice = vngTwice + CHR$(1) + key + CHR$(2) + "00000001"
        p = p + LEN(key) + 2
        n = VAL(MID$(vngTwice, p, 8))
        DO
            n = n + 1: k = key + "#" + LTRIM$(STR$(n))
        LOOP WHILE INSTR(vngUsed, CHR$(1) + k + CHR$(1))
        MID$(vngTwice, p, 8) = RIGHT$("0000000" + LTRIM$(STR$(n)), 8)
    END IF
    vngUsed = vngUsed + k + CHR$(1)
    vnId$ = k
END FUNCTION

' The id of the next element on the page (keeps the focus across turns).
FUNCTION vnHid$
    vngSeq = vngSeq + 1
    vnHid$ = "vn" + LTRIM$(STR$(vngSeq))
END FUNCTION

' -1 when this turn takes an event of kind for the widget id.
FUNCTION vnHit% (id AS STRING, kind AS STRING)
    vnHit% = 0
    IF vngPhase = 1 AND vngEvId = id AND vngEvKind = kind THEN vnHit% = -1
END FUNCTION

' The number chosen in a widget of count choices: what the browser sent, or
' chosen. An event can come from any program, so only 0 to count is taken, and
' nothing above 32,767, the largest number the widgets can give back.
FUNCTION vnChoice& (id AS STRING, chosen AS LONG, count AS LONG)
    DIM v AS DOUBLE
    IF chosen <= 32767 THEN vnChoice& = chosen ELSE vnChoice& = 0
    vngChanged = 0: vngEntered = 0
    IF NOT vnHit(id, "set") THEN EXIT FUNCTION
    IF NOT vnIsNumber(vngEvVal) THEN EXIT FUNCTION
    v = VAL(vngEvVal)
    IF v < 0 OR v > count OR v > 32767 OR v <> INT(v) THEN EXIT FUNCTION
    vnChoice& = v
    vngChanged = (v <> chosen)
END FUNCTION

' -1 when s is a number as a browser writes it (-2.5, 1e-7). VAL alone takes
' &H too, and stops the program when such a number is too long.
FUNCTION vnIsNumber% (s AS STRING)
    DIM i AS LONG, c AS LONG, digits AS LONG, dot AS LONG, ex AS LONG
    vnIsNumber% = 0
    IF LEN(s) > 32 THEN EXIT FUNCTION
    FOR i = 1 TO LEN(s)
        c = ASC(s, i)
        SELECT CASE c
            CASE 48 TO 57: digits = digits + 1
            CASE 43, 45 ' + -: at the start or after the e
                IF i > 1 AND i <> ex + 1 THEN EXIT FUNCTION
            CASE 46
                IF dot OR ex THEN EXIT FUNCTION
                dot = -1
            CASE 69, 101
                IF ex > 0 OR digits = 0 THEN EXIT FUNCTION
                ex = i: digits = 0
            CASE ELSE: EXIT FUNCTION
        END SELECT
    NEXT
    vnIsNumber% = (digits > 0)
END FUNCTION

' -1 when the request comes from a page of this view, or from a program that
' is not a browser (no Origin header).
FUNCTION vnOwnPage%
    DIM origin AS STRING, p AS LONG
    origin = LCASE$(RequestHeader("origin"))
    vnOwnPage% = -1
    IF origin = "" THEN EXIT FUNCTION
    p = INSTR(origin, "://")
    IF p THEN origin = MID$(origin, p + 3)
    IF origin <> LCASE$(RequestHeader("host")) THEN vnOwnPage% = 0
END FUNCTION

' The value of a text widget: what the browser sent, or value.
FUNCTION vnTake$ (id AS STRING, value AS STRING)
    DIM v AS STRING
    v = value: vngChanged = 0: vngEntered = 0
    IF vngPhase = 1 AND vngEvId = id AND (vngEvKind = "set" OR vngEvKind = "enter") THEN
        v = vngEvVal
        vngChanged = (v <> value)
        IF vngEvKind = "enter" THEN vngEntered = -1
    END IF
    vnTake$ = v
END FUNCTION

FUNCTION vnKind$ (kind AS STRING)
    SELECT CASE LCASE$(kind)
        CASE "ok", "warn", "error", "primary", "danger": vnKind$ = LCASE$(kind)
        CASE ELSE: vnKind$ = "info"
    END SELECT
END FUNCTION

FUNCTION vnNum$ (n AS DOUBLE)
    DIM s AS STRING
    s = LTRIM$(STR$(n))
    IF LEFT$(s, 1) = "." THEN s = "0" + s
    IF LEFT$(s, 2) = "-." THEN s = "-0" + MID$(s, 2)
    vnNum$ = s
END FUNCTION

FUNCTION vnCount& (list AS STRING)
    DIM n AS LONG, p AS LONG
    IF list = "" THEN vnCount& = 0: EXIT FUNCTION
    n = 1: p = INSTR(list, "|")
    DO WHILE p
        n = n + 1: p = INSTR(p + 1, list, "|")
    LOOP
    vnCount& = n
END FUNCTION

FUNCTION vnPart$ (list AS STRING, n AS LONG)
    DIM p AS LONG, q AS LONG, k AS LONG
    p = 1
    FOR k = 1 TO n - 1
        p = INSTR(p, list, "|") + 1
        IF p = 1 THEN vnPart$ = "": EXIT FUNCTION
    NEXT
    q = INSTR(p, list, "|"): IF q = 0 THEN q = LEN(list) + 1
    vnPart$ = MID$(list, p, q - p)
END FUNCTION

SUB vnOpenBrowser (url AS STRING)
    IF INSTR(_OS$, "[WINDOWS]") THEN
        SHELL _DONTWAIT "cmd /c start " + CHR$(34) + CHR$(34) + " " + CHR$(34) + url + CHR$(34)
    ELSEIF INSTR(_OS$, "[MACOSX]") THEN
        SHELL _DONTWAIT "open " + CHR$(34) + url + CHR$(34)
    ELSE
        SHELL _DONTWAIT "xdg-open " + CHR$(34) + url + CHR$(34) + " >/dev/null 2>&1"
    END IF
END SUB

' The whole page: the styles, the body and the script.
FUNCTION vnPage$ (body AS STRING)
    DIM s AS STRING
    s = "<!DOCTYPE html><html lang='en' data-theme='" + HtmlText(vngTheme) + "'><head><meta charset='utf-8'>"
    s = s + "<meta name='viewport' content='width=device-width, initial-scale=1'><title>" + HtmlText(vngTitle) + "</title>"
    s = s + "<style>" + vnCss$ + "</style></head><body><main id='vn-root' style='max-width:" + LTRIM$(STR$(vngWidth)) + "px'>" + CHR$(10)
    s = s + body + "</main><div id='vn-toasts'></div><script>" + vnScript$ + "</script></body></html>"
    vnPage$ = s
END FUNCTION

FUNCTION vnCss$
    DIM s AS STRING
    s = ":root{--bg:#f5f6f8;--fg:#1d2330;--muted:#6b7385;--card:#fff;--line:#dfe3ea;--accent:#2f6fed;--accent-fg:#fff;--danger:#d93a3a;--ok:#1f9d55;--warn:#c98a00;--sel:#e6efff;font-family:system-ui,-apple-system,'Segoe UI',Roboto,'Noto Sans Thai',sans-serif}"
    s = s + "[data-theme=dark]{--bg:#14171d;--fg:#e6e9ef;--muted:#9aa3b5;--card:#1d222b;--line:#2f3644;--accent:#5b8cff;--sel:#24324d}"
    s = s + "*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--fg);font-size:16px;line-height:1.5}"
    s = s + "main{margin:0 auto;padding:24px 20px 64px}h1,h2,h3{line-height:1.25;margin:.2em 0 .6em}p{margin:.4em 0 .9em}"
    s = s + ".vn-note{color:var(--muted);font-size:.9em}a{color:var(--accent)}hr{border:0;border-top:1px solid var(--line);margin:18px 0}"
    s = s + ".vn-card{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:16px 18px;margin:0 0 16px;box-shadow:0 1px 3px rgba(0,0,0,.06)}"
    s = s + ".vn-card h3{font-size:1.05em;margin:0 0 12px}"
    s = s + ".vn-row{display:flex;gap:12px;flex-wrap:wrap;align-items:flex-end;margin-bottom:8px}.vn-row>*{flex:1 1 0;min-width:0}.vn-row>.vn-btn{flex:0 0 auto}.vn-col{flex:1 1 0;min-width:200px;align-self:flex-start}"
    s = s + ".vn-field{display:block;margin:0 0 12px}.vn-field>span{display:block;font-size:.88em;color:var(--muted);margin-bottom:4px}"
    s = s + "input,textarea,select{font:inherit;color:inherit;background:var(--card);border:1px solid var(--line);border-radius:8px;padding:8px 10px;width:100%}"
    s = s + "input:focus,textarea:focus,select:focus{outline:2px solid var(--accent);outline-offset:-1px;border-color:var(--accent)}"
    s = s + "input[type=range]{padding:0;border:0;background:none;accent-color:var(--accent)}input[type=color]{height:40px;padding:2px}"
    s = s + ".vn-check{display:flex;gap:8px;align-items:center;margin:0 0 10px;cursor:pointer}.vn-check input,.vn-radio input{width:auto;accent-color:var(--accent)}"
    s = s + ".vn-radio{border:0;padding:0;margin:0 0 12px}.vn-radio legend{font-size:.88em;color:var(--muted);margin-bottom:4px;padding:0}.vn-radio label{display:inline-flex;gap:6px;align-items:center;margin-right:16px;cursor:pointer}"
    s = s + ".vn-btn{font:inherit;cursor:pointer;border:1px solid var(--line);background:var(--card);color:var(--fg);border-radius:8px;padding:8px 16px;margin:0 8px 12px 0}"
    s = s + ".vn-btn:hover{border-color:var(--accent)}.vn-btn:active{transform:translateY(1px)}"
    s = s + ".vn-btn.vn-primary{background:var(--accent);border-color:var(--accent);color:var(--accent-fg)}.vn-btn.vn-danger{background:var(--danger);border-color:var(--danger);color:#fff}"
    s = s + ".vn-progress{position:relative;height:22px;border-radius:11px;background:var(--line);overflow:hidden;margin:0 0 12px}"
    s = s + ".vn-progress>div{height:100%;background:var(--accent);transition:width .3s}.vn-progress>span{position:absolute;inset:0;text-align:center;font-size:.8em;line-height:22px}"
    s = s + ".vn-busy>div{width:35%;animation:vnbusy 1.2s ease-in-out infinite}@keyframes vnbusy{0%{margin-left:-35%}100%{margin-left:100%}}"
    s = s + ".vn-table{overflow-x:auto;margin:0 0 12px;border:1px solid var(--line);border-radius:10px;background:var(--card)}"
    s = s + "table{border-collapse:collapse;width:100%}th,td{padding:8px 12px;text-align:left;border-bottom:1px solid var(--line)}th{font-size:.85em;color:var(--muted);font-weight:600}"
    s = s + "tbody tr{cursor:pointer}tbody tr:hover{background:var(--sel)}tbody tr:last-child td{border-bottom:0}.vn-r{text-align:right}"
    s = s + ".vn-list{list-style:none;margin:0 0 12px;padding:0;border:1px solid var(--line);border-radius:10px;background:var(--card);overflow:hidden}"
    s = s + ".vn-list li{padding:8px 12px;border-bottom:1px solid var(--line);cursor:pointer}.vn-list li:last-child{border-bottom:0}.vn-list li:hover{background:var(--sel)}"
    s = s + "tr.vn-sel,li.vn-sel{background:var(--sel);font-weight:600}"
    s = s + ".vn-alert{border-radius:10px;padding:10px 14px;margin:0 0 12px;border:1px solid;background:var(--card)}"
    s = s + ".vn-alert.vn-info{border-color:var(--accent)}.vn-alert.vn-ok{border-color:var(--ok)}.vn-alert.vn-warn{border-color:var(--warn)}.vn-alert.vn-error{border-color:var(--danger)}"
    s = s + "#vn-toasts{position:fixed;right:16px;bottom:16px;display:flex;flex-direction:column;gap:8px;z-index:9}"
    s = s + ".vn-toast{background:var(--fg);color:var(--bg);padding:10px 16px;border-radius:10px;box-shadow:0 4px 14px rgba(0,0,0,.2);transition:opacity .4s;max-width:340px}"
    s = s + ".vn-toast.vn-ok{background:var(--ok);color:#fff}.vn-toast.vn-warn{background:var(--warn);color:#fff}.vn-toast.vn-error{background:var(--danger);color:#fff}.vn-gone{opacity:0}"
    s = s + "#vn-root .vn-toast{display:none}.vn-offline body{opacity:.6}"
    vnCss$ = s
END FUNCTION

FUNCTION vnScript$
    DIM s AS STRING
    ' out: the widgets of the events sent whose answer has not come, in order
    s = "(function(){var root=document.getElementById('vn-root'),box=document.getElementById('vn-toasts'),q=[],busy=false,typing={},out=[],tick=null,ws=null,live=false,wait=500;"
    s = s + "function meta(){var m=document.getElementById('vn-meta');if(!m)return;if(m.dataset.title)document.title=m.dataset.title;"
    s = s + "document.documentElement.dataset.theme=m.dataset.theme||'light';root.style.maxWidth=(m.dataset.width||760)+'px';"
    s = s + "var r=+m.dataset.refresh||0;if(tick){clearInterval(tick);tick=null}if(r>0)tick=setInterval(function(){if(!live&&!busy&&!q.length&&!Object.keys(typing).length)send('','tick','')},r*1000);"
    s = s + "root.querySelectorAll('.vn-toast').forEach(function(t){box.appendChild(t);setTimeout(function(){t.classList.add('vn-gone');setTimeout(function(){t.remove()},400)},3000)})}"
    s = s + "function online(on){document.documentElement.classList.toggle('vn-offline',!on)}"
    ' an event goes over the WebSocket; while there is none, as a POST
    s = s + "function send(id,k,v){var m='e='+encodeURIComponent(id)+'&k='+k+'&v='+encodeURIComponent(v);out.push(k=='set'||k=='enter'?id:'');"
    s = s + "if(live&&!busy&&!q.length)ws.send(m);else{q.push(m);pump()}}"
    s = s + "function pump(){if(busy||!q.length)return;busy=true;fetch('/_vn/event',{method:'POST',headers:{'Content-Type':'application/x-www-form-urlencoded'},body:q.shift()})"
    s = s + ".then(function(r){if(!r.ok)throw r;online(true);return r.text()}).then(function(h){apply(h,true)})"
    s = s + ".catch(function(){out.shift();if(!live)online(false)}).then(function(){busy=false;pump()})}"
    ' the socket: "r" or "p", a line end, the HTML; it comes back when it drops
    s = s + "function connect(){if(!window.WebSocket)return;var c;try{c=new WebSocket((location.protocol=='https:'?'wss://':'ws://')+location.host+'/_vn/ws')}catch(x){return}ws=c;"
    s = s + "c.onopen=function(){live=true;wait=500;online(true)};"
    s = s + "c.onmessage=function(ev){var d=String(ev.data),n=d.indexOf('\n');if(n>0)apply(d.slice(n+1),d.slice(0,n)=='r')};"
    s = s + "c.onclose=function(){if(ws!==c)return;var was=live;live=false;ws=null;if(was)out=[];if(!busy&&!q.length)send('','tick','');setTimeout(connect,wait);wait=Math.min(wait*2,5000)}}"
    ' a text box keeps what is typed in it until the program has had it
    s = s + "function apply(h,mine){if(mine)out.shift();var a=document.activeElement,fid='',v,s,e,keep=false;"
    s = s + "if(a&&a.id&&root.contains(a)){fid=a.id;if(a.tagName=='INPUT'||a.tagName=='TEXTAREA'){keep=!!typing[a.dataset.id]||out.indexOf(a.dataset.id)>=0;v=a.value;try{s=a.selectionStart;e=a.selectionEnd}catch(x){}}}"
    s = s + "root.innerHTML=h;meta();if(fid){var n=document.getElementById(fid);if(n){if(keep)n.value=v;n.focus();try{if(s!=null)n.setSelectionRange(s,e)}catch(x){}}}}"
    s = s + "function val(t){return t.type=='checkbox'?(t.checked?'1':'0'):t.value}"
    s = s + "function texty(t){return t.tagName=='TEXTAREA'||(t.tagName=='INPUT'&&['checkbox','radio','range','color','date','time'].indexOf(t.type)<0)}"
    s = s + "function flush(){for(var id in typing){clearTimeout(typing[id].t);var el=typing[id].el;delete typing[id];send(id,'set',el.value)}}"
    s = s + "root.addEventListener('click',function(ev){var t=ev.target.closest('[data-k]');if(!t||!root.contains(t))return;"
    s = s + "if(t.dataset.k=='click'){flush();send(t.dataset.id,'click','')}else if(t.dataset.k=='row'){var r=ev.target.closest('[data-row]');if(r){flush();send(t.dataset.id,'set',r.dataset.row)}}});"
    s = s + "root.addEventListener('input',function(ev){var t=ev.target;if(!t.dataset||t.dataset.k!='set')return;"
    s = s + "if(t.type=='range'){var o=t.parentNode.querySelector('output');if(o)o.textContent=t.value;return}if(!texty(t))return;"
    s = s + "var id=t.dataset.id;if(typing[id])clearTimeout(typing[id].t);typing[id]={el:t,t:setTimeout(function(){delete typing[id];send(id,'set',t.value)},350)}});"
    s = s + "root.addEventListener('change',function(ev){var t=ev.target;if(!t.dataset||t.dataset.k!='set')return;var id=t.dataset.id;"
    s = s + "if(texty(t)){if(typing[id]){clearTimeout(typing[id].t);delete typing[id];send(id,'set',t.value)}return}send(id,'set',val(t))});"
    s = s + "root.addEventListener('keydown',function(ev){var t=ev.target;if(ev.key=='Enter'&&t.tagName=='INPUT'&&t.dataset&&t.dataset.k=='set'&&texty(t)){"
    s = s + "var id=t.dataset.id;if(typing[id]){clearTimeout(typing[id].t);delete typing[id]}ev.preventDefault();send(id,'enter',t.value)}});"
    s = s + "meta();connect()})();"
    vnScript$ = s
END FUNCTION
