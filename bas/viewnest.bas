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
DIM SHARED vngSeq AS LONG, vngNextId AS STRING
DIM SHARED vngChanged AS LONG, vngEntered AS LONG
DIM SHARED vngDepth AS LONG, vngCloser(1 TO 32) AS STRING
DIM SHARED vngTurns AS LONG, vngActive AS DOUBLE

' the names of the widgets of this turn, found by a hash of the name (vnIdAt): the
' last number given to a name used more than once, the next with the same hash
DIM SHARED vngIdN AS LONG, vngIdHead(0 TO 1023) AS LONG
REDIM SHARED vngIdKey(1 TO 64) AS STRING, vngIdLast(1 TO 64) AS LONG, vngIdNext(1 TO 64) AS LONG

' where the drawn page goes: 0 the answer to a request, 1 the socket of the
' event (and, when vngShare, the other pages), 2 only the socket vngTarget,
' 3 the pages that wait to be drawn
DIM SHARED vngMode AS LONG, vngTarget AS LONG, vngShare AS LONG
DIM SHARED vngUpdate AS LONG, vngLastDraw AS DOUBLE

' A drawing is made of parts: a widget, or a box with all that is in it. vngLens
' has their lengths (4 bytes each), vngPartAt is where the next one begins. A page is
' sent only what differs from the drawing it has: vngKept are the drawings that pages
' have, vngKeptLens their parts, vngKeptUse how many pages have each one.
DIM SHARED vngLens AS STRING, vngPartAt AS LONG
DIM SHARED vngBody AS STRING, vngDiff AS STRING, vngDiffFrom AS LONG, vngKeptNow AS LONG
DIM SHARED vngKeptN AS LONG
REDIM SHARED vngKept(1 TO 8) AS STRING, vngKeptLens(1 TO 8) AS STRING, vngKeptUse(1 TO 8) AS LONG

' the open pages: the id of the socket, the address shown (with its query),
' the visitor, and whether it waits to be drawn (vngTodo of them do; vngRound:
' for ViewUpdate or ViewRefresh); whether its script takes differences, and the
' drawing it has (0 none)
DIM SHARED vngSkN AS LONG, vngTodo AS LONG, vngRound AS LONG
REDIM SHARED vngSkId(1 TO 16) AS LONG, vngSkAt(1 TO 16) AS STRING, vngSkWho(1 TO 16) AS STRING, vngSkTodo(1 TO 16) AS LONG
REDIM SHARED vngSkDiffs(1 TO 16) AS LONG, vngSkHas(1 TO 16) AS LONG

' the address and the visitor of this turn; vngPrivate once the program has
' asked for the visitor. What ViewSet keeps of each one, and when it was used
DIM SHARED vngAt AS STRING, vngWho AS STRING, vngPrivate AS LONG, vngParams AS STRING
DIM SHARED vngVisN AS LONG, vngVisUse AS _INTEGER64, vngVisLast AS LONG
REDIM SHARED vngVisId(1 TO 16) AS STRING, vngVisBag(1 TO 16) AS STRING, vngVisAt(1 TO 16) AS _INTEGER64

' the pages of ViewAddPage
DIM SHARED vngPageN AS LONG
REDIM SHARED vngPageAt(1 TO 8) AS STRING, vngPageTitle(1 TO 8) AS STRING

' the files of ViewImage, ViewVideo and ViewAudio, and those of ViewDownload
DIM SHARED vngMediaN AS LONG, vngGiveN AS LONG
REDIM SHARED vngMediaFile(1 TO 8) AS STRING, vngMediaKey(1 TO 8) AS STRING
REDIM SHARED vngGiveKey(1 TO 8) AS STRING, vngGiveName(1 TO 8) AS STRING, vngGiveType(1 TO 8) AS STRING
REDIM SHARED vngGiveData(1 TO 8) AS STRING, vngGiveAt(1 TO 8) AS DOUBLE

' the event: the value for the widget being drawn (vnHit), the widgets of a
' form, the file of ViewUpload, the button or cell of a ViewTable
DIM SHARED vngVal AS STRING, vngOwnVal AS STRING
DIM SHARED vngFormN AS LONG, vngFormId(1 TO 1000) AS STRING, vngFormVal(1 TO 1000) AS STRING
DIM SHARED vngFileName AS STRING, vngFileType AS STRING, vngFileData AS STRING
DIM SHARED vngTblAct AS STRING, vngTblRow AS LONG, vngTblCol AS LONG

' what was said about the next widget (ViewHint, ViewError ...), and about the
' one being drawn
DIM SHARED vngNextHint AS STRING, vngNextError AS STRING, vngNextPlace AS STRING, vngNextSug AS STRING
DIM SHARED vngNextReq AS LONG, vngNextOff AS LONG
DIM SHARED vngHint AS STRING, vngWrong AS STRING, vngPlace AS STRING, vngSug AS STRING
DIM SHARED vngReq AS LONG, vngOff AS LONG, vngAsk AS STRING, vngLastHid AS STRING

' the look, and the numbers of the next chart (8 bytes each)
DIM SHARED vngLang AS STRING, vngColors AS STRING, vngCssOwn AS STRING, vngJsOwn AS STRING
DIM SHARED vngPageCss AS STRING, vngPageJs AS STRING
DIM SHARED vngChartN AS LONG, vngChartName(1 TO 8) AS STRING, vngChartVal(1 TO 8) AS STRING

vngTheme = "light"
vngWidth = 760
vngLang = "en"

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
    vnNoPages: vngUpdate = 0: vngLastDraw = TIMER(.001): vngActive = vngLastDraw
    PRINT "viewnest: " + ViewUrl$
    IF openBrowser AND ENVIRON$("VIEWNEST_NO_BROWSER") = "" THEN vnOpenBrowser ViewUrl$
END SUB

' Waits for the next turn: -1 when the loop has to run, 0 after ViewStop.
'   DO WHILE ViewOpen ... LOOP
FUNCTION ViewOpen%
    DIM d AS DOUBLE
    DO
        IF ViewPoll THEN vngActive = TIMER(.001): ViewOpen% = -1: EXIT FUNCTION
        IF NOT vngOpen THEN ViewOpen% = 0: EXIT FUNCTION
        ' after 10 quiet seconds the sleeps are longer, so that a view nobody uses
        ' takes next to nothing
        d = TIMER(.001) - vngActive
        IF d < 0 OR d > 10 THEN _DELAY 0.009 ELSE _DELAY 0.002
    LOOP
END FUNCTION

' Like ViewOpen but never waits: -1 when the loop has to run now, else 0.
FUNCTION ViewPoll%
    DIM m AS STRING, i AS LONG
    ViewPoll% = 0
    vnFinish
    IF vngPhase = 1 THEN ' the event is taken: now the turn that draws
        vngPhase = 2: vngUpdate = 0: vnBegin
        vngEvId = "": vngEvKind = "": vngEvVal = "": vngFormN = 0: vngFileData = ""
        ViewPoll% = -1: EXIT FUNCTION
    END IF
    vngPhase = 0
    IF NOT vngOpen THEN EXIT FUNCTION
    vngEvId = "": vngEvKind = "": vngEvVal = ""
    vngFull = 0: vngMode = 0: vngShare = 0: vngTarget = 0: vngAt = "/": vngWho = ""
    IF vngTodo = 0 THEN
        vngRound = 0
        ' ViewUpdate or ViewRefresh: a turn drawn for every open page. One asked for
        ' while a page is drawn counts too, so at most about 30 a second: a loop that
        ' always asks leaves time for the requests
        IF vngSkN > 0 AND NOT vngStopping THEN
            IF (vngUpdate AND vnSince# >= .03) OR (vngRefresh > 0 AND vnSince# >= vngRefresh) THEN
                vngUpdate = 0: vngRound = -1: vnMarkAll 0
            END IF
        END IF
    END IF
    IF vngTodo > 0 THEN
        FOR i = 1 TO vngSkN
            IF vngSkTodo(i) THEN EXIT FOR
        NEXT
        vngPhase = 2: vngMode = 3
        vngTarget = vngSkId(i): vngAt = vngSkAt(i): vngWho = vngSkWho(i)
        vnBegin
        ViewPoll% = -1: EXIT FUNCTION
    END IF
    IF NOT WebPoll THEN
        IF vngStopping THEN vngOpen = 0: vngStopping = 0: vnNoPages
        EXIT FUNCTION
    END IF
    vngWho = vnWhoAsks$
    IF SocketOpened("/_vn/ws") THEN
        ' a page (new, or back after its socket dropped) gets the view as it is now
        vnComeFrom QueryField("g")
        vnSetSock SocketId, vngAt, vngWho
        vngSkDiffs(vnSockAt(SocketId)) = (QueryField("d") = "1")
        vngPhase = 2: vngMode = 2: vngTarget = SocketId
    ELSEIF SocketMessage("/_vn/ws") THEN
        m = SocketText
        vngMode = 1: vngTarget = SocketId
        i = vnSockAt(vngTarget)
        IF i THEN vngAt = vngSkAt(i): vngWho = vngSkWho(i)
        vnComeFrom vnField$(m, "g")
        vnSetSock vngTarget, vngAt, vngWho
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
        vnComeFrom FormField("g")
        vnTakeEvent FormField("e"), FormField("k"), FormField("v")
    ELSEIF Route("POST", "/_vn/upload") THEN
        IF NOT vnOwnPage THEN ReplyStatus 403: EXIT FUNCTION
        vnComeFrom QueryField("g")
        vngFileName = vnFileName$(QueryField("n")): vngFileData = RequestBody
        vngFileType = LCASE$(LEFT$(QueryField("t"), 100))
        vnTakeEvent QueryField("e"), "file", ""
    ELSEIF Route("GET", "/_vn/file/:key") THEN
        vnGiveFile Param("key"): EXIT FUNCTION
    ELSEIF Route("GET", "/_vn/media/:key") THEN
        vnGiveMedia Param("key"): EXIT FUNCTION
    ELSEIF vngPageN > 0 AND (RequestMethod = "GET" OR RequestMethod = "HEAD") THEN
        IF vnIsPage(RequestPath) AND NOT Replied THEN vngPhase = 2: vngFull = -1
    END IF
    IF vngFull THEN
        vnComeFrom RequestPath + _IIF(QueryString <> "", "?" + QueryString, "")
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
    vngOpen = 0: vngPhase = 0: vnNoPages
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

' "light" (the default), "dark", or "auto": what the computer of the visitor
' uses.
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

' A colour of the theme: "accent", "background", "text", "muted", "card",
' "line", "selected", "ok", "warn" or "danger". css is a colour as CSS writes
' it ("#e91e63", "teal"); dark the one of the dark theme (the same when "").
SUB ViewColor (part AS STRING, css AS STRING, OPTIONAL dark AS STRING = "")
    DIM v AS STRING, d AS STRING, k AS STRING
    SELECT CASE LCASE$(part)
        CASE "accent": k = "accent"
        CASE "background": k = "bg"
        CASE "text": k = "fg"
        CASE "muted": k = "muted"
        CASE "card": k = "card"
        CASE "line": k = "line"
        CASE "selected": k = "sel"
        CASE "ok", "warn", "danger": k = LCASE$(part)
        CASE ELSE: EXIT SUB
    END SELECT
    d = dark: IF d = "" THEN d = css
    IF NOT vnIsColor(css) OR NOT vnIsColor(d) THEN EXIT SUB
    v = "--" + k + ":" + css: d = "--" + k + ":" + d
    IF k = "accent" THEN v = v + ";--accent-fg:" + vnInk$(css): d = d + ";--accent-fg:" + vnInk$(MID$(d, 10))
    vnBagSet vngColors, k, ":root{" + v + "}[data-theme=dark]{" + d + "}"
END SUB

' The language of the page and of its own words (Search, Next, Close ...):
' "en" (the default) or "th".
SUB ViewLanguage (code AS STRING)
    vngLang = LCASE$(code)
END SUB

' CSS of your own, for the whole app; the last call counts. "" for none.
SUB ViewCss (css AS STRING)
    vngCssOwn = css
END SUB

' JavaScript of your own, run when a page is loaded (call it before the loop).
' viewnest.send(name, value) in it is ViewEvent in the program, and the event
' "viewnest:draw" comes to the document after every drawing.
SUB ViewScript (js AS STRING)
    vngJsOwn = js
END SUB

' How many turns the loop has run (both kinds).
FUNCTION ViewTurns&
    ViewTurns& = vngTurns
END FUNCTION

'-------------------------------------------------------------------------------
' Pages with addresses
'-------------------------------------------------------------------------------

' An address of the app beside "/", such as "/orders" or "/orders/:id" (a
' part with : takes anything: ViewParam). Pages with a title are the links of
' ViewNav; "/" can be added too, for its title. Call it after ViewApp, before
' the loop.
SUB ViewAddPage (address AS STRING, OPTIONAL title AS STRING = "")
    DIM i AS LONG
    FOR i = 1 TO vngPageN
        IF vngPageAt(i) = address THEN vngPageTitle(i) = title: EXIT SUB
    NEXT
    IF vngPageN >= UBOUND(vngPageAt) THEN
        REDIM _PRESERVE vngPageAt(1 TO vngPageN * 2) AS STRING
        REDIM _PRESERVE vngPageTitle(1 TO vngPageN * 2) AS STRING
    END IF
    vngPageN = vngPageN + 1
    vngPageAt(vngPageN) = address: vngPageTitle(vngPageN) = title
END SUB

' -1 when the page being drawn has this address:
'   IF ViewPage("/orders/:id") THEN ViewText "Order " + ViewParam("id")
FUNCTION ViewPage% (address AS STRING)
    ViewPage% = 0
    IF vngPhase = 0 THEN EXIT FUNCTION
    vngParams = ""
    ViewPage% = vnMatch(address, vnPathOnly$(vngAt), -1)
END FUNCTION

' The part of the address that :name took in the ViewPage that was -1.
FUNCTION ViewParam$ (partName AS STRING)
    ViewParam$ = vnBagGet$(vngParams, partName, "")
END FUNCTION

' The address of the page being drawn, without the query: "/orders/7".
FUNCTION ViewPath$
    IF vngPhase THEN ViewPath$ = vnUtf8$(UrlDecode(vnPathOnly$(vngAt), 0)) ELSE ViewPath$ = ""
END FUNCTION

' A value of the query of the address: "2" for ViewQuery("page") in
' /orders?page=2.
FUNCTION ViewQuery$ (fieldName AS STRING, OPTIONAL whenMissing AS STRING = "")
    DIM p AS LONG, f AS STRING
    ViewQuery$ = whenMissing
    p = INSTR(vngAt, "?")
    IF p = 0 OR vngPhase = 0 THEN EXIT FUNCTION
    f = UrlEncode(fieldName) + "="
    IF INSTR("&" + MID$(vngAt, p + 1), "&" + f) THEN ViewQuery$ = vnUtf8$(vnField$(MID$(vngAt, p + 1), UrlEncode(fieldName)))
END FUNCTION

' Takes the page that sent this event to another address, one of the app
' (ViewAddPage) or any other. Every open page in a turn of ViewUpdate.
SUB ViewGo (address AS STRING)
    IF vnIsPage(address) THEN
        vnDo "go", address
    ELSEIF vnSafeUrl$(address) <> "" THEN
        vnDo "load", address
    END IF
END SUB

' Links to the pages that have a title, the one shown marked.
SUB ViewNav
    DIM s AS STRING, i AS LONG
    s = "<nav class='vn-nav' data-key='nav'>"
    FOR i = 1 TO vngPageN
        IF vngPageTitle(i) <> "" AND INSTR(vngPageAt(i), "/:") = 0 THEN
            s = s + "<a data-go href='" + HtmlText(vngPageAt(i)) + "'"
            IF vnMatch(vngPageAt(i), vnPathOnly$(vngAt), 0) THEN s = s + " aria-current='page'"
            s = s + ">" + HtmlText(vngPageTitle(i)) + "</a>"
        END IF
    NEXT
    vnPut s + "</nav>"
END SUB

' Where the page is: titles and their addresses, separated by |. The last
' title is the page itself:  ViewCrumbs "Home|Orders|No. 7", "/|/orders"
SUB ViewCrumbs (titles AS STRING, addresses AS STRING)
    DIM s AS STRING, i AS LONG, n AS LONG
    n = vnCount(titles)
    s = "<nav class='vn-crumbs' aria-label='Breadcrumb'><ol>"
    FOR i = 1 TO n
        IF i < n AND i <= vnCount(addresses) THEN
            s = s + "<li>" + vnAnchor$(vnPart$(titles, i), vnPart$(addresses, i)) + "</li>"
        ELSEIF i = n THEN
            s = s + "<li aria-current='page'>" + HtmlText(vnPart$(titles, i)) + "</li>"
        ELSE
            s = s + "<li>" + HtmlText(vnPart$(titles, i)) + "</li>"
        END IF
    NEXT
    vnPut s + "</ol></nav>"
END SUB

'-------------------------------------------------------------------------------
' Visitors
'-------------------------------------------------------------------------------

' The browser this turn is for: letters that are the same in all its tabs
' and after a reload (a cookie). From the first use of ViewVisitor, ViewGet or
' ViewSet, every visitor's page is drawn in a turn of its own.
FUNCTION ViewVisitor$
    vngPrivate = -1
    IF vngWho = "" THEN
        vngWho = RandomToken(16)
        IF RequestMethod <> "" AND NOT Replied THEN SetCookie "vn_visitor", vngWho, 31536000
        IF vngPhase > 0 AND vngTarget > 0 THEN vnSetSock vngTarget, vngAt, vngWho
    END IF
    ViewVisitor$ = vngWho
END FUNCTION

' A value kept for this visitor (ViewSet); whenMissing when there is none.
' What is in a plain variable is the same for everybody.
FUNCTION ViewGet$ (valueName AS STRING, OPTIONAL whenMissing AS STRING = "")
    DIM i AS LONG
    ViewGet$ = whenMissing
    i = vnVisitor(ViewVisitor$, 0)
    IF i THEN ViewGet$ = vnBagGet$(vngVisBag(i), valueName, whenMissing)
END FUNCTION

' Keeps a value for this visitor until the program ends: the values of the
' last 10,000 visitors are kept.
'   nick$ = ViewInput("Name", ViewGet("nick")): ViewSet "nick", nick$
SUB ViewSet (valueName AS STRING, value AS STRING)
    DIM i AS LONG
    i = vnVisitor(ViewVisitor$, -1)
    vnBagSet vngVisBag(i), valueName, value
END SUB

'-------------------------------------------------------------------------------
' Text
'-------------------------------------------------------------------------------

' A heading; level 1 is the largest (default 2).
SUB ViewHeading (text AS STRING, OPTIONAL level AS LONG = 2)
    DIM h AS STRING
    IF vngPhase <> 2 THEN EXIT SUB
    IF level < 1 OR level > 6 THEN h = "h2" ELSE h = "h" + LTRIM$(STR$(level))
    vnPut "<" + h + ">" + HtmlText(text) + "</" + h + ">"
END SUB

' A paragraph of text.
SUB ViewText (text AS STRING)
    IF vngPhase = 2 THEN vnPut "<p>" + HtmlText(text) + "</p>"
END SUB

' Small grey text.
SUB ViewNote (text AS STRING)
    IF vngPhase = 2 THEN vnPut "<p class='vn-note'>" + HtmlText(text) + "</p>"
END SUB

' A link to url (opens in a new tab when it leaves the view).
SUB ViewLink (text AS STRING, url AS STRING)
    DIM u AS STRING
    IF vngPhase <> 2 THEN EXIT SUB
    IF vngPageN > 0 AND vnIsPage(url) THEN vnPut "<p>" + vnAnchor$(text, url) + "</p>": EXIT SUB
    u = vnSafeUrl$(url): IF u = "" THEN u = "#"
    vnPut "<p><a href='" + HtmlText(u) + "' target='_blank' rel='noopener'>" + HtmlText(text) + "</a></p>"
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

' A word in a frame: kind "info" (default), "ok", "warn" or "error".
SUB ViewBadge (text AS STRING, OPTIONAL kind AS STRING = "info")
    vnPut "<span class='vn-badge vn-" + vnKind$(kind) + "'>" + HtmlText(text) + "</span>"
END SUB

' A number that matters, large, with its name. change is how it moved: one
' that starts with + is green, one with - red.
SUB ViewMetric (label AS STRING, value AS STRING, OPTIONAL change AS STRING = "")
    DIM s AS STRING, k AS STRING
    s = "<div class='vn-metric'><span>" + HtmlText(label) + "</span><b>" + HtmlText(value) + "</b>"
    IF LEFT$(change, 1) = "+" THEN k = " class='vn-ok'"
    IF LEFT$(change, 1) = "-" THEN k = " class='vn-error'"
    IF change <> "" THEN s = s + "<small" + k + ">" + HtmlText(change) + "</small>"
    vnPut s + "</div>"
END SUB

' The steps of a job, separated by |: those before current are done.
SUB ViewSteps (steps AS STRING, current AS LONG)
    DIM s AS STRING, i AS LONG
    s = "<ol class='vn-steps'>"
    FOR i = 1 TO vnCount(steps)
        IF i < current THEN
            s = s + "<li class='vn-past'><b>&#10003;</b>"
        ELSEIF i = current THEN
            s = s + "<li aria-current='step'><b>" + LTRIM$(STR$(i)) + "</b>"
        ELSE
            s = s + "<li><b>" + LTRIM$(STR$(i)) + "</b>"
        END IF
        s = s + HtmlText(vnPart$(steps, i)) + "</li>"
    NEXT
    vnPut s + "</ol>"
END SUB

' A round picture of a person, or the first letters of the name.
SUB ViewAvatar (personName AS STRING, OPTIONAL image AS STRING = "")
    DIM u AS STRING
    IF image <> "" THEN u = vnSource$(image)
    IF u <> "" THEN
        vnPut "<img class='vn-avatar' src='" + HtmlText(u) + "' alt='" + HtmlText(personName) + "'>"
    ELSE
        vnPut "<span class='vn-avatar' role='img' aria-label='" + HtmlText(personName) + "'>" + HtmlText(vnInitials$(personName)) + "</span>"
    END IF
END SUB

' A picture: a file on the computer of the program, an address (https://...),
' or bytes of the program with ViewDataUrl. alt says what is on it, for those
' who cannot see it. pixels is its width (0 its own).
SUB ViewImage (source AS STRING, OPTIONAL alt AS STRING = "", OPTIONAL pixels AS LONG = 0)
    DIM w AS STRING
    IF vngPhase <> 2 THEN EXIT SUB
    IF pixels > 0 THEN w = " width='" + LTRIM$(STR$(pixels)) + "'"
    vnPut "<div class='vn-figure'><img src='" + HtmlText(vnSource$(source)) + "' alt='" + HtmlText(alt) + "'" + w + "></div>"
END SUB

' A video with its buttons; source as in ViewImage.
SUB ViewVideo (source AS STRING)
    DIM u AS STRING
    IF vngPhase <> 2 THEN EXIT SUB
    u = vnSource$(source)
    vnPut "<div class='vn-figure'><video controls playsinline preload='metadata' data-key='v:" + HtmlText(u) + "' src='" + HtmlText(u) + "'></video></div>"
END SUB

' A sound with its buttons; source as in ViewImage.
SUB ViewAudio (source AS STRING)
    DIM u AS STRING
    IF vngPhase <> 2 THEN EXIT SUB
    u = vnSource$(source)
    vnPut "<div class='vn-figure'><audio controls preload='metadata' data-key='s:" + HtmlText(u) + "' src='" + HtmlText(u) + "'></audio></div>"
END SUB

' Bytes as an address, for ViewImage: ViewDataUrl(png$, "image/png").
FUNCTION ViewDataUrl$ (bytes AS STRING, contentType AS STRING)
    ViewDataUrl$ = "data:" + contentType + ";base64," + Base64_Encode$(bytes)
END FUNCTION

' Lines of a program as they are, with a button that copies them.
SUB ViewCode (text AS STRING, OPTIONAL language AS STRING = "")
    DIM c AS STRING
    IF language <> "" THEN c = " class='language-" + HtmlText(language) + "'"
    vnPut "<div class='vn-code'><pre tabindex='0'><code" + c + ">" + HtmlText(text) + "</code></pre><button type='button' class='vn-btn' data-copy data-wt='copy'>Copy</button></div>"
END SUB

' Text in Markdown (see MarkdownHtml of webnest); HTML in it shows as text.
SUB ViewMarkdown (text AS STRING)
    IF vngPhase = 2 THEN vnPut "<div class='vn-md'>" + MarkdownHtml(text) + "</div>"
END SUB

' A button that copies text to the clipboard of the visitor.
SUB ViewCopy (caption AS STRING, text AS STRING)
    vnPut "<button type='button' class='vn-btn' data-key='copy" + vnHid$ + "' data-copy='" + HtmlText(text) + "'>" + HtmlText(caption) + "</button>"
END SUB

' Gives the page that sent this event a file to save:
'   IF ViewButton("Export") THEN ViewDownload "report.csv", csv$
' The browser has a minute to fetch it.
SUB ViewDownload (fileName AS STRING, bytes AS STRING, OPTIONAL contentType AS STRING = "")
    DIM i AS LONG, k AS LONG
    IF vngPhase = 0 THEN EXIT SUB
    FOR i = 1 TO vngGiveN
        IF vngGiveKey(i) = "" AND k = 0 THEN k = i
    NEXT
    IF k = 0 THEN
        IF vngGiveN >= UBOUND(vngGiveKey) THEN
            i = vngGiveN * 2
            REDIM _PRESERVE vngGiveKey(1 TO i) AS STRING, vngGiveName(1 TO i) AS STRING
            REDIM _PRESERVE vngGiveType(1 TO i) AS STRING, vngGiveData(1 TO i) AS STRING, vngGiveAt(1 TO i) AS DOUBLE
        END IF
        vngGiveN = vngGiveN + 1: k = vngGiveN
    END IF
    vngGiveKey(k) = RandomToken(16): vngGiveName(k) = vnFileName$(fileName)
    vngGiveType(k) = contentType: vngGiveData(k) = bytes: vngGiveAt(k) = TIMER(.001)
    IF contentType = "" THEN vngGiveType(k) = MimeType(fileName)
    vnDo "get", "/_vn/file/" + vngGiveKey(k)
END SUB

' A wheel that turns while something is waited for.
SUB ViewSpinner (OPTIONAL text AS STRING = "")
    vnPut "<div class='vn-spin' role='status'><i></i>" + HtmlText(text) + "</div>"
END SUB

' Grey bars in the place of text that is still to come.
SUB ViewSkeleton (OPTIONAL lineCount AS LONG = 3)
    DIM s AS STRING, i AS LONG
    FOR i = 1 TO lineCount
        IF i > 100 THEN EXIT FOR
        s = s + "<i></i>"
    NEXT
    vnPut "<div class='vn-bones' aria-hidden='true'>" + s + "</div>"
END SUB

' HTML of your own, put in as it is. Escape text in it with HtmlText.
SUB ViewHtml (html AS STRING)
    vnPut html
END SUB

'-------------------------------------------------------------------------------
' Charts
'-------------------------------------------------------------------------------

' The numbers of the next ViewChart, one call for each line or set of bars
' (up to 8): the first count of values, or all of them.
SUB ViewChartData (seriesName AS STRING, values() AS DOUBLE, OPTIONAL count AS LONG = -1)
    DIM i AS LONG, n AS LONG, v AS DOUBLE, s AS STRING
    IF vngPhase <> 2 OR vngChartN >= 8 THEN EXIT SUB
    n = UBOUND(values) - LBOUND(values) + 1
    IF count >= 0 AND count < n THEN n = count
    s = SPACE$(n * 8)
    FOR i = 1 TO n
        v = values(LBOUND(values) + i - 1)
        IF NOT (ABS(v) < 1D+100) THEN v = 0 ' not a number a chart can show
        MID$(s, i * 8 - 7, 8) = MKD$(v)
    NEXT
    vngChartN = vngChartN + 1
    vngChartName(vngChartN) = seriesName: vngChartVal(vngChartN) = s
END SUB

' A chart of the numbers of ViewChartData: kind "line", "area", "bar" or
' "pie" (the first numbers only). labels, separated by |, are below the
' numbers, or the names of the parts of a pie.
SUB ViewChart (kind AS STRING, title AS STRING, labels AS STRING)
    DIM s AS STRING, i AS LONG, k AS LONG, n AS LONG, any AS LONG
    IF vngPhase <> 2 THEN vngChartN = 0: EXIT SUB
    REDIM lb(1 TO 1) AS STRING
    FOR k = 1 TO vngChartN
        IF LEN(vngChartVal(k)) \ 8 > n THEN n = LEN(vngChartVal(k)) \ 8
    NEXT
    IF n > 0 THEN REDIM lb(1 TO n) AS STRING
    vnSplit labels, lb()
    s = "<figure class='vn-chart'><figcaption>" + HtmlText(title) + "</figcaption>"
    IF n = 0 THEN
        s = s + "<p class='vn-note' data-wt='none'>Nothing found</p>"
    ELSEIF LCASE$(kind) = "pie" THEN
        s = s + vnPie$(lb(), n)
    ELSE
        IF vngChartN > 1 THEN
            s = s + "<ul class='vn-legend'>"
            FOR k = 1 TO vngChartN
                s = s + "<li>" + vnSwatch$(k) + HtmlText(vngChartName(k)) + "</li>"
            NEXT
            s = s + "</ul>"
        END IF
        s = s + vnPlot$(LCASE$(kind), lb(), n)
    END IF
    ' the same numbers for a screen reader
    IF n > 0 AND n <= 400 THEN
        s = s + "<table class='vn-sr'><tr><th></th>"
        any = vngChartN: IF LCASE$(kind) = "pie" THEN any = 1
        FOR k = 1 TO any: s = s + "<th>" + HtmlText(vngChartName(k)) + "</th>": NEXT
        s = s + "</tr>"
        FOR i = 1 TO n
            s = s + "<tr><th>" + HtmlText(lb(i)) + "</th>"
            FOR k = 1 TO any
                s = s + "<td>"
                IF i * 8 <= LEN(vngChartVal(k)) THEN s = s + vnShow$(vnChartAt(k, i))
                s = s + "</td>"
            NEXT
            s = s + "</tr>"
        NEXT
        s = s + "</table>"
    END IF
    vngChartN = 0
    vnPut s + "</figure>"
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
    vngChanged = hit: vngEntered = 0
    ViewButton% = hit
    IF vngPhase <> 2 THEN EXIT FUNCTION
    c = "vn-btn"
    IF style <> "" THEN c = c + " vn-" + vnKind$(style)
    vnPutField "<button class='" + c + "' id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='click'" + vnAttr$ + ">" + HtmlText(caption) + "</button>"
END FUNCTION

' A line of text. kind: "text" (default), "password", "number", "email",
' "date", "time", "datetime-local", "month", "week", "search", "tel", "url" or
' "color". The value comes back as the user typed it.
FUNCTION ViewInput$ (caption AS STRING, value AS STRING, OPTIONAL kind AS STRING = "text")
    DIM id AS STRING, v AS STRING
    id = vnId$("i", caption)
    v = vnTake$(id, value)
    ViewInput$ = v
    IF vngPhase <> 2 THEN EXIT FUNCTION
    vnPutField "<label class='vn-field'><span>" + HtmlText(caption) + "</span><input type='" + HtmlText(LCASE$(kind)) + "' id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='set' value='" + HtmlText(v) + "'" + vnAttr$ + "></label>"
END FUNCTION

' Several lines of text.
FUNCTION ViewTextArea$ (caption AS STRING, value AS STRING, OPTIONAL rows AS LONG = 4)
    DIM id AS STRING, v AS STRING, first AS STRING
    id = vnId$("t", caption)
    v = vnTake$(id, value)
    ViewTextArea$ = v
    IF vngPhase <> 2 THEN EXIT FUNCTION
    IF LEFT$(v, 1) = CHR$(10) THEN first = CHR$(10) ' a browser leaves out one line end there
    vnPutField "<label class='vn-field'><span>" + HtmlText(caption) + "</span><textarea rows='" + LTRIM$(STR$(rows)) + "' id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='set'" + vnAttr$ + ">" + first + HtmlText(v) + "</textarea></label>"
END FUNCTION

' A box to tick: -1 or 0.
FUNCTION ViewCheck% (caption AS STRING, ticked AS LONG)
    ViewCheck% = vnTick("c", caption, ticked, "vn-check", "")
END FUNCTION

' A list that opens, of choices separated by |: the number of the chosen one
' (1 is the first, 0 none).
FUNCTION ViewSelect% (caption AS STRING, choices AS STRING, chosen AS LONG)
    DIM id AS STRING, v AS LONG, s AS STRING, i AS LONG, n AS LONG
    id = vnId$("s", caption)
    n = vnCount(choices)
    v = vnChoice(id, chosen, n)
    ViewSelect% = v
    IF vngPhase <> 2 THEN EXIT FUNCTION
    REDIM word(1 TO n + 1) AS STRING
    vnSplit choices, word()
    s = "<label class='vn-field'><span>" + HtmlText(caption) + "</span><select id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='set'" + vnAttr$ + ">"
    IF v < 1 OR v > n THEN s = s + "<option value='0' selected disabled></option>"
    FOR i = 1 TO n
        s = s + "<option value='" + LTRIM$(STR$(i)) + "'"
        IF i = v THEN s = s + " selected"
        s = s + ">" + HtmlText(word(i)) + "</option>"
    NEXT
    vnPutField s + "</select></label>"
END FUNCTION

' One choice of several, separated by |, all shown: the number of the chosen
' one (1 is the first, 0 none).
FUNCTION ViewRadio% (caption AS STRING, choices AS STRING, chosen AS LONG)
    DIM id AS STRING, v AS LONG, s AS STRING, i AS LONG, n AS LONG, grp AS STRING
    id = vnId$("r", caption)
    n = vnCount(choices)
    v = vnChoice(id, chosen, n)
    ViewRadio% = v
    IF vngPhase <> 2 THEN EXIT FUNCTION
    REDIM word(1 TO n + 1) AS STRING
    vnSplit choices, word()
    grp = vnHid$
    s = "<fieldset class='vn-radio'" + vnAttr$ + "><legend>" + HtmlText(caption) + "</legend>"
    FOR i = 1 TO n
        s = s + "<label><input type='radio' name='" + grp + "' id='" + grp + "-" + LTRIM$(STR$(i)) + "' value='" + LTRIM$(STR$(i)) + "' data-id='" + HtmlText(id) + "' data-k='set'"
        IF i = v THEN s = s + " checked"
        s = s + "><span>" + HtmlText(word(i)) + "</span></label>"
    NEXT
    vnPutField s + "</fieldset>"
END FUNCTION

' A handle to drag from low to high, in steps of stepBy.
FUNCTION ViewSlider# (caption AS STRING, value AS DOUBLE, low AS DOUBLE, high AS DOUBLE, OPTIONAL stepBy AS DOUBLE = 1)
    DIM id AS STRING, v AS DOUBLE
    id = vnId$("l", caption)
    v = value
    IF vnHit(id, "set") THEN
        IF vnIsNumber(vngVal) THEN v = VAL(vngVal)
    END IF
    IF v < low THEN v = low
    IF v > high THEN v = high
    vngChanged = (v <> value): vngEntered = 0
    ViewSlider# = v
    IF vngPhase <> 2 THEN EXIT FUNCTION
    vnPutField "<label class='vn-field'><span>" + HtmlText(caption) + " <output>" + vnNum$(v) + "</output></span><input type='range' id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='set' min='" + vnNum$(low) + "' max='" + vnNum$(high) + "' step='" + vnNum$(stepBy) + "' value='" + vnNum$(v) + "'" + vnAttr$ + "></label>"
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
' options, separated by |, add what a long table needs: "sort" (a click on a
' header), "search", "pages:20" (rows on a page), "edit:2,3" (columns to type
' in: the text goes to cells) and "buttons:Edit,Delete" in every row. The
' numbers of rows stay those of cells, however the table is sorted. See
' ViewTableAction for buttons and edits.
FUNCTION ViewTable% (headers AS STRING, cells() AS STRING, rows AS LONG, chosen AS LONG, OPTIONAL options AS STRING = "")
    DIM id AS STRING, v AS LONG, s AS STRING, r AS LONG, c AS LONG, n AS LONG
    DIM r0 AS LONG, c0 AS LONG, m AS LONG
    DIM edit AS STRING, btns AS STRING, look AS STRING, k AS LONG, t AS STRING
    id = vnId$("g", headers)
    n = vnCount(headers)
    r0 = LBOUND(cells, 1): c0 = LBOUND(cells, 2)
    IF r0 = 0 THEN r0 = 1
    IF c0 = 0 THEN c0 = 1
    m = rows
    IF m > UBOUND(cells, 1) - r0 + 1 THEN m = UBOUND(cells, 1) - r0 + 1
    v = vnChoice(id, chosen, m)
    IF n > UBOUND(cells, 2) - c0 + 1 THEN n = UBOUND(cells, 2) - c0 + 1
    vngTblAct = "": vngTblRow = 0: vngTblCol = 0
    IF options <> "" THEN
        edit = vnOption$(options, "edit"): btns = vnCommas$(vnOption$(options, "buttons"))
        IF vnHit(id, "act") THEN
            ' row,button
            r = vnWhole(vnPart$(vnCommas$(vngVal), 1)): k = vnWhole(vnPart$(vnCommas$(vngVal), 2))
            IF r >= 1 AND r <= m AND k >= 1 AND k <= vnCount(btns) THEN vngTblAct = vnPart$(btns, k): vngTblRow = r
        ELSEIF vnHit(id, "cell") THEN
            ' row,column,text
            r = vnWhole(LEFT$(vngVal, INSTR(vngVal + ",", ",") - 1))
            t = MID$(vngVal, INSTR(vngVal + ",", ",") + 1)
            c = vnWhole(LEFT$(t, INSTR(t + ",", ",") - 1))
            IF r >= 1 AND r <= m AND c >= 1 AND c <= n AND INSTR("," + edit + ",", "," + LTRIM$(STR$(c)) + ",") > 0 THEN
                t = MID$(t, INSTR(t + ",", ",") + 1)
                IF cells(r0 + r - 1, c0 + c - 1) <> t THEN
                    cells(r0 + r - 1, c0 + c - 1) = t
                    vngChanged = -1: vngTblAct = "edit": vngTblRow = r: vngTblCol = c
                END IF
            END IF
        END IF
        IF vnOption$(options, "sort") <> "" THEN look = "sort "
        IF vnOption$(options, "search") <> "" THEN look = look + "search "
        k = vnWhole(vnOption$(options, "pages"))
        IF k > 0 THEN look = look + "pages "
        IF look <> "" THEN look = " data-opt='" + RTRIM$(look) + "'"
        IF k > 0 THEN look = look + " data-size='" + LTRIM$(STR$(k)) + "'"
    END IF
    ViewTable% = v
    IF vngPhase <> 2 THEN EXIT FUNCTION
    REDIM opener(1 TO n + 1) AS STRING, title(1 TO n + 1) AS STRING, edits(1 TO n + 1) AS LONG
    REDIM word(1 TO vnCount(btns) + 1) AS STRING
    vnSplit headers, title()
    vnSplit btns, word()
    s = "<div class='vn-table'" + look + "><table id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='row'><thead><tr>"
    FOR c = 1 TO n
        opener(c) = "<td>"
        IF RIGHT$(title(c), 1) = ">" THEN
            title(c) = LEFT$(title(c), LEN(title(c)) - 1): opener(c) = "<td class='vn-r'>"
            s = s + "<th class='vn-r'>" + HtmlText(title(c)) + "</th>"
        ELSE
            s = s + "<th>" + HtmlText(title(c)) + "</th>"
        END IF
        edits(c) = INSTR("," + edit + ",", "," + LTRIM$(STR$(c)) + ",") > 0
    NEXT
    IF btns <> "" THEN s = s + "<th data-no='1'></th>"
    s = s + "</tr></thead><tbody>"
    FOR r = 1 TO m
        s = s + "<tr data-row='" + LTRIM$(STR$(r)) + "'"
        IF r = v THEN s = s + " class='vn-sel'"
        s = s + ">"
        FOR c = 1 TO n
            t = HtmlText(cells(r0 + r - 1, c0 + c - 1))
            IF edits(c) THEN
                t = "<input type='text' class='vn-cell' aria-label='" + HtmlText(title(c)) + STR$(r) + "' data-id='" + HtmlText(id) + "' data-k='cell' data-rc='" + LTRIM$(STR$(r)) + "," + LTRIM$(STR$(c)) + "' value='" + t + "'"
                IF vngOff THEN t = t + " disabled"
                t = t + ">"
            END IF
            s = s + opener(c) + t + "</td>"
        NEXT
        IF btns <> "" THEN
            s = s + "<td data-no='1' class='vn-do-cell'>"
            FOR k = 1 TO UBOUND(word) - 1
                s = s + "<button type='button' class='vn-btn' data-id='" + HtmlText(id) + "' data-k='act' data-v='" + LTRIM$(STR$(r)) + "," + LTRIM$(STR$(k)) + "'"
                IF vngOff THEN s = s + " disabled"
                s = s + ">" + HtmlText(word(k)) + "</button>"
            NEXT
            s = s + "</td>"
        END IF
        s = s + "</tr>"
    NEXT
    vnPut s + "</tbody></table></div>"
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
    ViewList% = v
    IF vngPhase <> 2 THEN EXIT FUNCTION
    s = "<ul class='vn-list' id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='row'>"
    FOR i = 1 TO n
        s = s + "<li data-row='" + LTRIM$(STR$(i)) + "'"
        IF i = v THEN s = s + " class='vn-sel'"
        s = s + ">" + HtmlText(items(b + i - 1)) + "</li>"
    NEXT
    vnPut s + "</ul>"
END FUNCTION

' A number: only what is a number and between low and high comes back (the
' nearest when it is outside). It is sent with Enter or when the box is left.
FUNCTION ViewNumber# (caption AS STRING, value AS DOUBLE, OPTIONAL low AS DOUBLE = -1D+300, OPTIONAL high AS DOUBLE = 1D+300, OPTIONAL stepBy AS DOUBLE = 0)
    DIM id AS STRING, v AS DOUBLE, s AS STRING
    id = vnId$("n", caption)
    v = value
    IF vnHit(id, "set") OR vnHit(id, "enter") THEN
        IF vnIsNumber(vngVal) THEN v = VAL(vngVal)
    END IF
    IF v < low THEN v = low
    IF v > high THEN v = high
    vngChanged = (v <> value): vngEntered = vnHit(id, "enter")
    ViewNumber# = v
    IF vngPhase <> 2 THEN EXIT FUNCTION
    s = "<label class='vn-field'><span>" + HtmlText(caption) + "</span><input type='number' id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='set' data-late='1'"
    IF low > -1D+300 THEN s = s + " min='" + vnNum$(low) + "'"
    IF high < 1D+300 THEN s = s + " max='" + vnNum$(high) + "'"
    IF stepBy > 0 THEN s = s + " step='" + vnNum$(stepBy) + "'" ELSE s = s + " step='any'"
    vnPutField s + " value='" + vnNum$(v) + "'" + vnAttr$ + "></label>"
END FUNCTION

' A switch, on or off: -1 or 0.
FUNCTION ViewSwitch% (caption AS STRING, ticked AS LONG)
    ViewSwitch% = vnTick("w", caption, ticked, "vn-check vn-switch", " role='switch'")
END FUNCTION

' Any number of choices, separated by |, each with a box to tick. chosen and
' the value that comes back are the numbers of the ticked ones: "1,3".
FUNCTION ViewMulti$ (caption AS STRING, choices AS STRING, chosen AS STRING)
    DIM id AS STRING, v AS STRING, s AS STRING, i AS LONG, n AS LONG
    id = vnId$("m", caption)
    n = vnCount(choices)
    v = vnPicks$(chosen, n)
    IF vnHit(id, "set") THEN v = vnPicks$(vngVal, n)
    vngChanged = (v <> vnPicks$(chosen, n)): vngEntered = 0
    ViewMulti$ = v
    IF vngPhase <> 2 THEN EXIT FUNCTION
    REDIM word(1 TO n + 1) AS STRING
    vnSplit choices, word()
    s = "<fieldset class='vn-radio vn-many' data-id='" + HtmlText(id) + "' data-k='many' data-t='multi' id='" + vnHid$ + "'" + vnAttr$ + "><legend>" + HtmlText(caption) + "</legend>"
    FOR i = 1 TO n
        s = s + "<label><input type='checkbox' value='" + LTRIM$(STR$(i)) + "'"
        IF ViewPicked(v, i) THEN s = s + " checked"
        s = s + "><span>" + HtmlText(word(i)) + "</span></label>"
    NEXT
    vnPutField s + "</fieldset>"
END FUNCTION

' -1 when number is one of the numbers of a ViewMulti: ViewPicked("1,3", 3).
FUNCTION ViewPicked% (chosen AS STRING, number AS LONG)
    ViewPicked% = INSTR("," + chosen + ",", "," + LTRIM$(STR$(number)) + ",") > 0
END FUNCTION

' Words the visitor types, each with a button that removes it: "red|blue".
' Enter or a comma ends a word.
FUNCTION ViewTags$ (caption AS STRING, tags AS STRING)
    DIM id AS STRING, v AS STRING, s AS STRING, i AS LONG, h AS STRING
    id = vnId$("z", caption)
    v = tags
    IF vnHit(id, "set") THEN v = vnTagList$(vngVal)
    vngChanged = (v <> tags): vngEntered = 0
    ViewTags$ = v
    IF vngPhase <> 2 THEN EXIT FUNCTION
    h = vnHid$
    s = "<div class='vn-tags' data-id='" + HtmlText(id) + "' data-k='many' data-t='tags'><span id='" + h + "-l'>" + HtmlText(caption) + "</span><div><ul>"
    FOR i = 1 TO vnCount(v)
        s = s + "<li data-tag='" + HtmlText(vnPart$(v, i)) + "'>" + HtmlText(vnPart$(v, i)) + "<button type='button' data-rm='1' data-w='remove'"
        IF vngOff THEN s = s + " disabled"
        s = s + ">&#215;</button></li>"
    NEXT
    vnPutField s + "</ul><input type='text' maxlength='100' id='" + h + "' aria-labelledby='" + h + "-l'" + vnAttr$ + "></div></div>"
END FUNCTION

' Stars to click: 1 to stars, 0 none yet.
FUNCTION ViewRating% (caption AS STRING, value AS LONG, OPTIONAL stars AS LONG = 5)
    DIM id AS STRING, v AS LONG, s AS STRING, i AS LONG, n AS LONG, h AS STRING
    id = vnId$("y", caption)
    n = stars: IF n > 20 THEN n = 20
    v = vnChoice(id, value, n)
    ViewRating% = v
    IF vngPhase <> 2 THEN EXIT FUNCTION
    h = vnHid$
    s = "<fieldset class='vn-radio vn-rate' id='" + h + "'" + vnAttr$ + "><legend>" + HtmlText(caption) + "</legend><div>"
    FOR i = 1 TO n
        s = s + "<label"
        IF i <= v THEN s = s + " class='vn-on'"
        s = s + "><input type='radio' name='" + h + "' id='" + h + "-" + LTRIM$(STR$(i)) + "' value='" + LTRIM$(STR$(i)) + "' aria-label='" + LTRIM$(STR$(i)) + "' data-id='" + HtmlText(id) + "' data-k='set'"
        IF i = v THEN s = s + " checked"
        s = s + ">&#9733;</label>"
    NEXT
    vnPutField s + "</div></fieldset>"
END FUNCTION

' Two handles between low and high: "20,80" is from 20 to 80 (ViewLow and
' ViewHigh give the numbers; "" is all of it).
FUNCTION ViewRange$ (caption AS STRING, value AS STRING, low AS DOUBLE, high AS DOUBLE, OPTIONAL stepBy AS DOUBLE = 1)
    DIM id AS STRING, v AS STRING, w AS STRING, s AS STRING, h AS STRING, i AS LONG
    id = vnId$("h", caption)
    w = vnBetween$(value, low, high)
    v = w
    IF vnHit(id, "set") THEN
        IF vnIsRange(vngVal) THEN v = vnBetween$(vngVal, low, high)
    END IF
    vngChanged = (v <> w): vngEntered = 0
    ViewRange$ = v
    IF vngPhase <> 2 THEN EXIT FUNCTION
    h = vnHid$
    s = "<div class='vn-two' role='group' aria-labelledby='" + h + "-l' data-id='" + HtmlText(id) + "' data-k='many' data-t='range'><span id='" + h + "-l'>" + HtmlText(caption) + " <output>" + vnNum$(ViewLow(v)) + " - " + vnNum$(ViewHigh(v)) + "</output></span><div>"
    FOR i = 1 TO 2
        s = s + "<input type='range' id='" + h + "-" + LTRIM$(STR$(i)) + "' data-w='" + _IIF(i = 1, "low", "high") + "' min='" + vnNum$(low) + "' max='" + vnNum$(high) + "' step='" + vnNum$(stepBy) + "' value='"
        IF i = 1 THEN s = s + vnNum$(ViewLow(v)) ELSE s = s + vnNum$(ViewHigh(v))
        s = s + "'"
        ' in the upper half the lower handle is on top: both may be at the end
        IF i = 1 AND ViewLow(v) > (low + high) / 2 THEN s = s + " style='z-index:1'"
        IF vngOff THEN s = s + " disabled"
        s = s + ">"
    NEXT
    vnPutField s + "</div></div>"
END FUNCTION

' The lower number of a ViewRange.
FUNCTION ViewLow# (range AS STRING)
    ViewLow# = 0
    IF vnIsRange(range) THEN ViewLow# = VAL(LEFT$(range, INSTR(range, ",") - 1))
END FUNCTION

' The higher number of a ViewRange.
FUNCTION ViewHigh# (range AS STRING)
    ViewHigh# = 0
    IF vnIsRange(range) THEN ViewHigh# = VAL(MID$(range, INSTR(range, ",") + 1))
END FUNCTION

' A box that takes files: -1 in the turn a file has come, one turn for each
' (ViewFileName, ViewFileData, ViewFileType). accept is what the browser
' offers, such as ".csv,.txt" or "image/*": look at the file all the same.
' Files over 8 MB are refused; WebMaxBody changes that.
FUNCTION ViewUpload% (caption AS STRING, OPTIONAL accept AS STRING = "", OPTIONAL several AS LONG = 0)
    DIM id AS STRING, hit AS LONG, s AS STRING
    id = vnId$("j", caption)
    hit = vnHit(id, "file")
    vngChanged = hit: vngEntered = 0
    s = "<label class='vn-field'><span>" + HtmlText(caption) + "</span><input type='file' id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='file'"
    IF accept <> "" THEN s = s + " accept='" + HtmlText(accept) + "'"
    IF several THEN s = s + " multiple"
    vnPutField s + vnAttr$ + "></label>"
    ViewUpload% = hit
END FUNCTION

' The name of the file of ViewUpload, without folders and without signs a
' file name may not have. Somebody else chose it: it can be that of a file
' the program has already.
FUNCTION ViewFileName$
    ViewFileName$ = vngFileName
END FUNCTION

' The bytes of the file of ViewUpload, in the turn ViewUpload is -1.
FUNCTION ViewFileData$
    ViewFileData$ = vngFileData
END FUNCTION

' What the browser says the file of ViewUpload is: "image/png".
FUNCTION ViewFileType$
    ViewFileType$ = vngFileType
END FUNCTION

' Tabs, separated by |: the number of the open one. Draw what is on it after.
'   part = ViewTabs("Orders|Customers", part)
'   IF part = 1 THEN ...
FUNCTION ViewTabs% (tabs AS STRING, chosen AS LONG)
    DIM id AS STRING, v AS LONG, s AS STRING, i AS LONG
    id = vnId$("a", tabs)
    v = vnChoice(id, chosen, vnCount(tabs))
    IF v < 1 THEN v = 1
    ViewTabs% = v
    IF vngPhase <> 2 THEN EXIT FUNCTION
    s = "<div class='vn-tabs' role='tablist'>"
    FOR i = 1 TO vnCount(tabs)
        s = s + "<button type='button' role='tab' data-id='" + HtmlText(id) + "' data-k='pick' data-v='" + LTRIM$(STR$(i)) + "' aria-selected='"
        IF i = v THEN s = s + "true'" ELSE s = s + "false' tabindex='-1'"
        s = s + ">" + HtmlText(vnPart$(tabs, i)) + "</button>"
    NEXT
    vnPut s + "</div>"
END FUNCTION

' Buttons for the pages of a long list: the number of the page, 1 to pages.
FUNCTION ViewPager% (page AS LONG, pages AS LONG)
    DIM id AS STRING, v AS LONG, s AS STRING, i AS LONG, n AS LONG
    id = vnId$("p", "pager")
    n = pages: IF n < 1 THEN n = 1
    v = vnChoice(id, page, n)
    IF v < 1 THEN v = 1
    IF v > n THEN v = n
    ViewPager% = v
    IF vngPhase <> 2 THEN EXIT FUNCTION
    s = "<nav class='vn-pager' data-w='pages'>" + vnPageButton$(id, v - 1, n, "<", "prev", 0)
    FOR i = 1 TO n
        IF i > 1 AND i < v - 2 THEN i = v - 2: s = s + "<span>...</span>"
        IF i > v + 2 AND i < n THEN i = n: s = s + "<span>...</span>"
        s = s + vnPageButton$(id, i, n, LTRIM$(STR$(i)), "", i = v)
    NEXT
    vnPut s + vnPageButton$(id, v + 1, n, ">", "next", 0) + "</nav>"
END FUNCTION

' A button that asks question first: -1 in the turn after the visitor said
' yes. style as in ViewButton.
FUNCTION ViewConfirm% (caption AS STRING, question AS STRING, OPTIONAL style AS STRING = "")
    vngAsk = " data-ask='" + HtmlText(question) + "'"
    ViewConfirm% = ViewButton(caption, style)
END FUNCTION

' Keys that do something, such as "Ctrl+S", "F2" or "?": -1 in the turn after
' they were pressed. Keys without Ctrl or Alt do nothing in a text box.
FUNCTION ViewKey% (keys AS STRING)
    DIM id AS STRING, k AS STRING, m AS STRING
    k = LCASE$(keys)
    id = vnId$("k", k)
    IF INSTR(k, "ctrl+") THEN m = "ctrl+"
    IF INSTR(k, "alt+") THEN m = m + "alt+"
    IF INSTR(k, "shift+") THEN m = m + "shift+"
    vngChanged = vnHit(id, "click"): vngEntered = 0
    IF NOT vngOff THEN vnPut "<span hidden data-id='" + HtmlText(id) + "' data-keys='" + HtmlText(m + vnLastKey$(k)) + "'></span>"
    ViewKey% = vngChanged
END FUNCTION

' Items inside items: two spaces before an item put it one level deeper. The
' number of the chosen one (1 is the first, 0 none). opened 0 shows only the
' first level until the visitor opens more.
FUNCTION ViewTree% (items() AS STRING, count AS LONG, chosen AS LONG, OPTIONAL opened AS LONG = -1)
    DIM id AS STRING, v AS LONG, s AS STRING, i AS LONG, b AS LONG, n AS LONG
    DIM t AS STRING, lev AS LONG, was AS LONG
    b = LBOUND(items)
    n = count
    IF n > UBOUND(items) - b + 1 THEN n = UBOUND(items) - b + 1
    id = vnId$("e", "tree")
    v = vnChoice(id, chosen, n)
    IF vngPhase = 2 THEN
        s = "<ul class='vn-list vn-tree' role='tree' id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='row'"
        IF opened = 0 THEN s = s + " data-shut='1'"
        s = s + ">"
        FOR i = 1 TO n
            t = items(b + i - 1)
            lev = (LEN(t) - LEN(LTRIM$(t))) \ 2 + 1
            IF lev > was + 1 THEN lev = was + 1
            was = lev
            s = s + "<li role='treeitem' aria-level='" + LTRIM$(STR$(lev)) + "' style='padding-left:" + LTRIM$(STR$(lev * 20 - 8)) + "px' data-row='" + LTRIM$(STR$(i)) + "'"
            IF i = v THEN s = s + " class='vn-sel'"
            s = s + "><i class='vn-fold'></i>" + HtmlText(LTRIM$(t)) + "</li>"
        NEXT
        vnPut s + "</ul>"
    END IF
    ViewTree% = v
END FUNCTION

' A talk: count messages, who said each, and a box for the next one, which
' comes back in the turn it was sent ("" else). The messages of me are on the
' right.
FUNCTION ViewChat$ (caption AS STRING, who() AS STRING, messages() AS STRING, count AS LONG, OPTIONAL me AS STRING = "")
    DIM id AS STRING, s AS STRING, i AS LONG, n AS LONG
    id = vnId$("q", caption)
    ViewChat$ = "": vngEntered = 0: vngChanged = 0
    IF vnHit(id, "say") THEN
        IF LTRIM$(vngVal) <> "" THEN ViewChat$ = vngVal: vngChanged = -1
    END IF
    IF vngPhase <> 2 THEN EXIT FUNCTION
    n = count
    IF n > UBOUND(who) - LBOUND(who) + 1 THEN n = UBOUND(who) - LBOUND(who) + 1
    IF n > UBOUND(messages) - LBOUND(messages) + 1 THEN n = UBOUND(messages) - LBOUND(messages) + 1
    s = "<div class='vn-chat'><div class='vn-log' role='log' tabindex='0' aria-label='" + HtmlText(caption) + "'>"
    FOR i = 0 TO n - 1
        IF who(LBOUND(who) + i) = me THEN s = s + "<div class='vn-me'>" ELSE s = s + "<div>"
        s = s + "<b>" + HtmlText(who(LBOUND(who) + i)) + "</b>" + HtmlText(messages(LBOUND(messages) + i)) + "</div>"
    NEXT
    s = s + "</div><div class='vn-say'><input type='text' autocomplete='off' aria-label='" + HtmlText(caption) + "' placeholder='" + HtmlText(caption) + "' id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='say'"
    IF vngOff THEN s = s + " disabled"
    vnPut s + "><button type='button' class='vn-btn vn-primary' data-k='said' data-wt='send'>Send</button></div></div>"
END FUNCTION

' The button of a row that was clicked in the ViewTable just drawn, "edit"
' when a cell was changed, else "". ViewTableRow and ViewTableColumn say where.
FUNCTION ViewTableAction$
    ViewTableAction$ = vngTblAct
END FUNCTION

' The row of ViewTableAction (0 when there is none).
FUNCTION ViewTableRow&
    ViewTableRow& = vngTblRow
END FUNCTION

' The column of the cell that was changed (0 when there is none).
FUNCTION ViewTableColumn&
    ViewTableColumn& = vngTblCol
END FUNCTION

' An element of your own: -1 in the turn it sent something. In ViewHtml,
' <button data-vn='like' data-value='3'> sends 3 when it is clicked and
' <input data-vn='size'> its value when it changes; so does
' viewnest.send('like', 3) in a ViewScript.
FUNCTION ViewEvent% (eventName AS STRING)
    ViewEvent% = 0
    IF vnHit("x:" + eventName, "set") THEN vngOwnVal = vngVal: ViewEvent% = -1
END FUNCTION

' What the element of ViewEvent sent.
FUNCTION ViewEventValue$
    ViewEventValue$ = vngOwnVal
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
' About the next widget
'-------------------------------------------------------------------------------

' Small text below the next widget.
SUB ViewHint (text AS STRING)
    vngNextHint = text
END SUB

' What is wrong with the value of the next widget, in red below it:
'   IF tried AND INSTR(mail$, "@") = 0 THEN ViewError "Not an e-mail address"
'   mail$ = ViewInput("E-mail", mail$)
SUB ViewError (text AS STRING)
    vngNextError = text
END SUB

' Grey text in the next ViewInput, ViewTextArea or ViewTags while it is empty.
SUB ViewPlaceholder (text AS STRING)
    vngNextPlace = text
END SUB

' Words the browser offers for the next ViewInput, separated by |.
SUB ViewSuggest (words AS STRING)
    vngNextSug = words
END SUB

' The next widget has to be filled in before its ViewForm is sent. The browser
' sees to that; a program that needs it looks for itself too.
SUB ViewRequired
    vngNextReq = -1
END SUB

' The next widget cannot be used (when off is not 0): what a page sends for it
' is ignored.
SUB ViewDisable (OPTIONAL off AS LONG = -1)
    vngNextOff = off
END SUB

'-------------------------------------------------------------------------------
' Forms
'-------------------------------------------------------------------------------

' A form, until ViewEnd: the widgets in it send nothing until its ViewSubmit
' is clicked or Enter is pressed. Then all their values come in one turn.
'   ViewForm
'       mail$ = ViewInput("E-mail", mail$)
'       IF ViewSubmit("Save") THEN ...
'   ViewEnd
SUB ViewForm
    vnOpenBox "<form novalidate class='vn-form' autocomplete='on'>", "</form>"
END SUB

' The button that sends the form, after the widgets: -1 in the turn the values
' came. style as in ViewButton.
FUNCTION ViewSubmit% (caption AS STRING, OPTIONAL style AS STRING = "primary")
    DIM id AS STRING, hit AS LONG, c AS STRING
    id = vnId$("u", caption)
    hit = vnHit(id, "form")
    c = "vn-btn"
    IF style <> "" THEN c = c + " vn-" + vnKind$(style)
    vnPutField "<button type='submit' class='" + c + "' id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='submit'" + vnAttr$ + ">" + HtmlText(caption) + "</button>"
    vngChanged = hit: vngEntered = 0
    ViewSubmit% = hit
END FUNCTION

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

' Cells of the same width until ViewEnd, each widget or card in one: at most
' columns side by side, fewer when they would be narrower than minPixels.
SUB ViewGrid (OPTIONAL columns AS LONG = 3, OPTIONAL minPixels AS LONG = 200)
    DIM n AS LONG, m AS STRING
    n = columns: IF n < 1 THEN n = 1
    m = LTRIM$(STR$(minPixels))
    vnOpenBox "<div class='vn-grid' style='grid-template-columns:repeat(auto-fit,minmax(min(100%,max(" + m + "px,(100% - " + LTRIM$(STR$((n - 1) * 12)) + "px)/" + LTRIM$(STR$(n)) + ")),1fr))'>", "</div>"
END SUB

' A part that opens and closes, until ViewEnd. Of those with the same group
' only one is open at a time (an accordion). Each page opens its own.
SUB ViewDetails (title AS STRING, OPTIONAL opened AS LONG = 0, OPTIONAL group AS STRING = "")
    DIM s AS STRING
    s = "<details class='vn-details' data-key='d:" + HtmlText(title) + "'"
    IF opened THEN s = s + " open"
    IF group <> "" THEN s = s + " name='" + HtmlText(group) + "'"
    vnOpenBox s + "><summary>" + HtmlText(title) + "</summary>", "</details>"
END SUB

' A window over the page while opened is not 0. When it gives -1, its widgets
' follow, until ViewEnd; 0 after the visitor closed it (the cross or Escape):
'   edit = ViewModal("Edit", edit)
'   IF edit THEN
'       ...
'       ViewEnd
'   END IF
FUNCTION ViewModal% (title AS STRING, opened AS LONG)
    DIM id AS STRING, hit AS LONG, q AS STRING
    id = vnId$("o", title)
    hit = vnHit(id, "click")
    vngChanged = hit: vngEntered = 0
    ViewModal% = 0
    IF opened = 0 OR hit THEN EXIT FUNCTION
    q = " data-id='" + HtmlText(id) + "'"
    vnOpenBox "<dialog class='vn-modal'" + q + " aria-label='" + HtmlText(title) + "'><h3>" + HtmlText(title) + "</h3>", "<button type='button' class='vn-x'" + q + " data-k='click' data-w='close'>&#215;</button></dialog>"
    ViewModal% = -1
END FUNCTION

' A bar at the left side of the window until ViewEnd, for ViewNav and what
' belongs to every page; on a phone it is at the top.
SUB ViewSidebar
    vnOpenBox "<aside class='vn-side' data-key='side'>", "</aside>"
END SUB

' Ends the last ViewRow, ViewColumn, ViewCard or other box.
SUB ViewEnd
    IF vngDepth = 0 THEN EXIT SUB
    vngDepth = vngDepth - 1
    vnPut vngCloser(vngDepth + 1)
END SUB

'-------------------------------------------------------------------------------
' The module's own
'-------------------------------------------------------------------------------

' A new turn: nothing drawn yet.
SUB vnBegin
    vngHtml = "": vngLens = "": vngPartAt = 0: vngSeq = 0: vngDepth = 0: vngNextId = ""
    vngIdN = 0: ERASE vngIdHead
    vngChanged = 0: vngEntered = 0: vngChartN = 0: vngAsk = "": vngParams = ""
    vngNextHint = "": vngNextError = "": vngNextPlace = "": vngNextSug = "": vngNextReq = 0: vngNextOff = 0
    vngTurns = vngTurns + 1
    IF vngGiveN THEN vnOldFiles
END SUB

' After the turn that drew the page: the answer.
' Over the socket a message is "r" (the answer to that page's own event) or
' "p" (pushed), a line end, then the HTML inside <main>; for the script of viewnest
' only what differs (vnSendPage).
SUB vnFinish
    DIM head AS STRING, own AS STRING, toasts AS STRING, lf AS STRING, i AS LONG, more AS STRING
    IF vngPhase <> 2 THEN EXIT SUB
    DO WHILE vngDepth > 0
        ViewEnd
    LOOP
    lf = CHR$(10)
    IF vngLang <> "en" THEN more = " data-lang='" + HtmlText(vngLang) + "'"
    head = "<div id='vn-meta' hidden data-title='" + HtmlText(vngTitle) + "' data-theme='" + HtmlText(vngTheme) + "' data-refresh='" + vnNum$(vngRefresh) + "' data-width='" + LTRIM$(STR$(vngWidth)) + "'" + more + "></div>" + lf
    more = MKL$(LEN(head))
    IF vngColors <> "" OR vngCssOwn <> "" THEN own = "<style data-key='css'>" + vnOwnCss$ + "</style>" + lf: more = more + MKL$(LEN(own))
    vngBody = head + own + vngHtml: vngHtml = ""
    vngLens = more + vngLens
    toasts = vngToasts: vngToasts = ""
    IF vngFull THEN
        SetHeader "Cache-Control", "no-store"
        ReplyHtml vnPage$(vngBody + toasts)
    ELSE
        vngDiffFrom = -1: vngKeptNow = 0
        SELECT CASE vngMode
            CASE 0
                SetHeader "Cache-Control", "no-store"
                ReplyHtml vngBody + toasts
                IF vngShare THEN vnMarkAll 0
            CASE 1
                vnSendPage vnSockAt(vngTarget), "r", toasts
                IF vngShare THEN vnMarkAll vngTarget
            CASE 2
                vnSendPage vnSockAt(vngTarget), "p", toasts
        END SELECT
        IF vngMode <> 3 OR NOT vngRound THEN toasts = ""
        ' the pages that show the same (the address, and the visitor once the
        ' program asks who it is) get this drawing; the others one of their own
        IF vngTodo > 0 THEN
            FOR i = 1 TO vngSkN
                IF vngSkTodo(i) THEN
                    IF vngSkId(i) = vngTarget OR (vngSkAt(i) = vngAt AND (vngPrivate = 0 OR (vngSkWho(i) = vngWho AND vngWho <> ""))) THEN
                        vngSkTodo(i) = 0: vngTodo = vngTodo - 1
                        vnSendPage i, "p", toasts
                    END IF
                END IF
            NEXT
        END IF
        IF vngMode = 3 OR vngShare THEN vngLastDraw = TIMER(.001)
    END IF
    vngBody = ""
    vngPhase = 0
END SUB

' Sends page i what was drawn (vngBody). The script of viewnest gets the kind, 1 or
' 0 (0: forget the drawing you have), then vnDiff$ and the toasts, as bytes.
SUB vnSendPage (i AS LONG, kind AS STRING, toasts AS STRING)
    DIM has AS LONG
    IF i = 0 THEN EXIT SUB
    IF NOT vngSkDiffs(i) THEN SocketSend vngSkId(i), kind + CHR$(10) + vngBody + toasts: EXIT SUB
    has = vngSkHas(i)
    IF has <> vngDiffFrom THEN vngDiff = vnDiff$(has): vngDiffFrom = has ' pages that have the same get the same
    IF vngDiff = "" AND toasts = "" AND kind = "p" THEN EXIT SUB ' it shows this already
    SocketSendBinary vngSkId(i), kind + _IIF(has > 0, "1", "0") + _IIF(vngDiff = "", CHR$(10), vngDiff) + toasts
    IF vngDiff = "" THEN EXIT SUB
    IF vngKeptNow = 0 THEN vngKeptNow = vnKeep&
    vngSkHas(i) = vngKeptNow
    IF vngKeptNow THEN vngKeptUse(vngKeptNow) = vngKeptUse(vngKeptNow) + 1
    vnLetGo has
END SUB

' Keeps the drawing for the next vnDiff$: its place, 0 when 64 MB are kept already
' (its pages get all of the next drawing then).
FUNCTION vnKeep&
    DIM i AS LONG, k AS LONG, total AS _INTEGER64
    vnKeep& = 0
    FOR i = 1 TO vngKeptN
        IF vngKeptUse(i) = 0 THEN k = i ELSE total = total + LEN(vngKept(i))
    NEXT
    IF total + LEN(vngBody) > 67108864 THEN EXIT FUNCTION
    IF k = 0 THEN
        IF vngKeptN >= UBOUND(vngKept) THEN
            i = vngKeptN * 2
            REDIM _PRESERVE vngKept(1 TO i) AS STRING, vngKeptLens(1 TO i) AS STRING, vngKeptUse(1 TO i) AS LONG
        END IF
        vngKeptN = vngKeptN + 1: k = vngKeptN
    END IF
    vngKept(k) = vngBody: vngKeptLens(k) = vngLens
    vnKeep& = k
END FUNCTION

' One page less has the drawing k.
SUB vnLetGo (k AS LONG)
    IF k = 0 THEN EXIT SUB
    vngKeptUse(k) = vngKeptUse(k) - 1
    IF vngKeptUse(k) = 0 THEN vngKept(k) = "": vngKeptLens(k) = ""
END SUB

' What makes the drawing now out of the kept one has (0: out of nothing); "" when
' they are the same. For every place that differs
'   |parts to leave,parts to take out,bytes the old and new parts begin with
'   alike,bytes they end with alike,the lengths of the new parts
' then a line end and the bytes in the middle of the new parts.
FUNCTION vnDiff$ (has AS LONG)
    DIM old AS STRING, oldLens AS STRING, n AS LONG, m AS LONG, i AS LONG, k AS LONG
    DIM p AS LONG, q AS LONG, a AS LONG, b AS LONG, w AS LONG, head AS STRING, bytes AS STRING
    DIM p0 AS LONG, q0 AS LONG
    IF has THEN old = vngKept(has): oldLens = vngKeptLens(has)
    vnDiff$ = ""
    IF old = vngBody AND oldLens = vngLens THEN EXIT FUNCTION
    n = LEN(oldLens) \ 4: m = LEN(vngLens) \ 4
    p = 1: q = 1
    IF n = m THEN
        ' part by part; k: how many alike came before this one
        FOR i = 1 TO n * 4 STEP 4
            a = CVL(MID$(oldLens, i, 4)): b = CVL(MID$(vngLens, i, 4))
            IF a = b THEN w = (MID$(old, p, a) = MID$(vngBody, q, b)) ELSE w = 0
            IF w THEN k = k + 1 ELSE vnPlace head, bytes, k, 1, MID$(old, p, a), MID$(vngBody, q, b), MID$(vngLens, i, 4): k = 0
            p = p + a: q = q + b
        NEXT
    ELSE
        ' some came or went: one place, between what is the same at both ends
        w = n: IF m < w THEN w = m
        DO WHILE i < w
            a = CVL(MID$(oldLens, i * 4 + 1, 4))
            IF a <> CVL(MID$(vngLens, i * 4 + 1, 4)) THEN EXIT DO
            IF MID$(old, p, a) <> MID$(vngBody, q, a) THEN EXIT DO
            i = i + 1: p = p + a: q = q + a
        LOOP
        p0 = LEN(old) + 1: q0 = LEN(vngBody) + 1
        DO WHILE i + k < w
            a = CVL(MID$(oldLens, (n - k) * 4 - 3, 4))
            IF a <> CVL(MID$(vngLens, (m - k) * 4 - 3, 4)) THEN EXIT DO
            IF MID$(old, p0 - a, a) <> MID$(vngBody, q0 - a, a) THEN EXIT DO
            k = k + 1: p0 = p0 - a: q0 = q0 - a
        LOOP
        vnPlace head, bytes, i, n - i - k, MID$(old, p, p0 - p), MID$(vngBody, q, q0 - q), MID$(vngLens, i * 4 + 1, (m - i - k) * 4)
    END IF
    vnDiff$ = head + CHR$(10) + bytes
END FUNCTION

' Adds one place that differs to head and bytes of vnDiff$: skip parts are left
' before it, was is the text of count parts, now the new text with parts of lens.
SUB vnPlace (head AS STRING, bytes AS STRING, skip AS LONG, count AS LONG, was AS STRING, now AS STRING, lens AS STRING)
    DIM a AS LONG, b AS LONG, i AS LONG, s AS STRING
    a = vnAlike&(was, now, 0, 0): b = vnAlike&(was, now, a, -1)
    s = "|" + LTRIM$(STR$(skip)) + "," + LTRIM$(STR$(count)) + "," + LTRIM$(STR$(a)) + "," + LTRIM$(STR$(b))
    FOR i = 1 TO LEN(lens) STEP 4
        s = s + "," + LTRIM$(STR$(CVL(MID$(lens, i, 4))))
    NEXT
    head = head + s
    bytes = bytes + MID$(now, a + 1, LEN(now) - a - b)
END SUB

' How many bytes a and b begin (or end) with alike, without the first skip bytes.
FUNCTION vnAlike& (a AS STRING, b AS STRING, skip AS LONG, atEnd AS LONG)
    DIM n AS LONG, h AS LONG, k AS LONG, same AS LONG
    n = LEN(a): IF LEN(b) < n THEN n = LEN(b)
    n = n - skip
    DO WHILE n > 0 ' the first half of what is left, until nothing is
        h = (n + 1) \ 2
        IF atEnd THEN
            same = (MID$(a, LEN(a) - k - h + 1, h) = MID$(b, LEN(b) - k - h + 1, h))
        ELSE
            same = (MID$(a, k + 1, h) = MID$(b, k + 1, h))
        END IF
        IF same THEN k = k + h: n = n - h ELSE n = h - 1
    LOOP
    vnAlike& = k
END FUNCTION

' An event of a page: a click, a change or Enter is taken in a turn of its
' own and the view drawn for every page; anything else (a refresh) is drawn.
SUB vnTakeEvent (id AS STRING, kind AS STRING, value AS STRING)
    vngEvId = id: vngEvKind = kind: vngEvVal = vnUtf8$(value): vngFormN = 0
    SELECT CASE kind
        CASE "click", "set", "enter", "form", "file", "cell", "act", "say"
            vngPhase = 1: vngShare = -1
            IF kind = "form" THEN vnFormFields value
        CASE ELSE
            vngPhase = 2
    END SELECT
END SUB

' The widgets of a form as a page sends them: name=value&name=value, encoded.
SUB vnFormFields (value AS STRING)
    DIM p AS LONG, q AS LONG, f AS STRING
    p = 1
    DO WHILE p <= LEN(value) AND vngFormN < 1000
        q = INSTR(p, value, "&"): IF q = 0 THEN q = LEN(value) + 1
        f = MID$(value, p, q - p): p = q + 1
        q = INSTR(f, "=")
        IF q > 1 THEN
            vngFormN = vngFormN + 1
            vngFormId(vngFormN) = UrlDecode(LEFT$(f, q - 1)): vngFormVal(vngFormN) = vnUtf8$(UrlDecode(MID$(f, q + 1)))
        END IF
    LOOP
END SUB

' The address a page says it shows, when it is one of the view.
SUB vnComeFrom (address AS STRING)
    IF address <> "" THEN IF vnIsPage(address) THEN vngAt = address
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

' The place of socket id in the list of open pages, 0 when it is not there.
FUNCTION vnSockAt& (id AS LONG)
    DIM i AS LONG
    vnSockAt& = 0
    FOR i = 1 TO vngSkN
        IF vngSkId(i) = id THEN vnSockAt& = i: EXIT FUNCTION
    NEXT
END FUNCTION

' Remembers what the page on socket id shows, and who looks at it.
SUB vnSetSock (id AS LONG, address AS STRING, who AS STRING)
    DIM i AS LONG
    i = vnSockAt(id)
    IF i = 0 THEN
        IF vngSkN >= UBOUND(vngSkId) THEN
            i = vngSkN * 2
            REDIM _PRESERVE vngSkId(1 TO i) AS LONG, vngSkAt(1 TO i) AS STRING, vngSkWho(1 TO i) AS STRING, vngSkTodo(1 TO i) AS LONG
            REDIM _PRESERVE vngSkDiffs(1 TO i) AS LONG, vngSkHas(1 TO i) AS LONG
        END IF
        vngSkN = vngSkN + 1: i = vngSkN
        vngSkId(i) = id: vngSkTodo(i) = 0: vngSkDiffs(i) = 0: vngSkHas(i) = 0
    END IF
    vngSkAt(i) = address: vngSkWho(i) = who
END SUB

SUB vnDropSock (id AS LONG)
    DIM i AS LONG
    i = vnSockAt(id)
    IF i = 0 THEN EXIT SUB
    IF vngSkTodo(i) THEN vngTodo = vngTodo - 1
    vnLetGo vngSkHas(i)
    FOR i = i TO vngSkN - 1
        vngSkId(i) = vngSkId(i + 1): vngSkAt(i) = vngSkAt(i + 1): vngSkWho(i) = vngSkWho(i + 1): vngSkTodo(i) = vngSkTodo(i + 1)
        vngSkDiffs(i) = vngSkDiffs(i + 1): vngSkHas(i) = vngSkHas(i + 1)
    NEXT
    vngSkN = vngSkN - 1
END SUB

' No page is open.
SUB vnNoPages
    DO WHILE vngSkN > 0
        vnDropSock vngSkId(vngSkN)
    LOOP
    vngTodo = 0
END SUB

' Every open page but the socket except (0 none) has to be drawn.
SUB vnMarkAll (except AS LONG)
    DIM i AS LONG
    vngTodo = 0
    FOR i = 1 TO vngSkN
        vngSkTodo(i) = (vngSkId(i) <> except)
        IF vngSkTodo(i) THEN vngTodo = vngTodo + 1
    NEXT
END SUB

' Seconds since every page was last drawn.
FUNCTION vnSince#
    DIM d AS DOUBLE
    d = TIMER(.001) - vngLastDraw
    IF d < 0 THEN d = d + 86400
    vnSince# = d
END FUNCTION

SUB vnPut (html AS STRING)
    IF vngPhase <> 2 THEN EXIT SUB
    vngHtml = vngHtml + html + CHR$(10)
    IF vngDepth = 0 THEN vngLens = vngLens + MKL$(LEN(vngHtml) - vngPartAt): vngPartAt = LEN(vngHtml)
END SUB

SUB vnOpenBox (opener AS STRING, closer AS STRING)
    IF vngDepth >= 32 THEN EXIT SUB
    vngDepth = vngDepth + 1
    vnPut opener
    vngCloser(vngDepth) = closer
END SUB

' The name of a widget: its kind and caption, made unique in the turn.
FUNCTION vnId$ (kind AS STRING, caption AS STRING)
    DIM key AS STRING, k AS STRING, i AS LONG
    IF vngNextId <> "" THEN key = kind + ":" + vngNextId ELSE key = kind + ":" + caption
    vngNextId = ""
    vngHint = vngNextHint: vngWrong = vngNextError: vngPlace = vngNextPlace: vngSug = vngNextSug
    vngReq = vngNextReq: vngOff = vngNextOff
    vngNextHint = "": vngNextError = "": vngNextPlace = "": vngNextSug = "": vngNextReq = 0: vngNextOff = 0
    k = key
    i = vnIdAt(key)
    IF i THEN
        DO
            vngIdLast(i) = vngIdLast(i) + 1: k = key + "#" + LTRIM$(STR$(vngIdLast(i)))
        LOOP WHILE vnIdAt(k)
    END IF
    IF vngIdN >= UBOUND(vngIdKey) THEN
        i = vngIdN * 2
        REDIM _PRESERVE vngIdKey(1 TO i) AS STRING, vngIdLast(1 TO i) AS LONG, vngIdNext(1 TO i) AS LONG
    END IF
    vngIdN = vngIdN + 1: i = Hash_Crc32(k) AND 1023
    vngIdKey(vngIdN) = k: vngIdLast(vngIdN) = 1
    vngIdNext(vngIdN) = vngIdHead(i): vngIdHead(i) = vngIdN
    vnId$ = k
END FUNCTION

' The place of a name among those of this turn, 0 when it is not used yet.
FUNCTION vnIdAt& (k AS STRING)
    DIM i AS LONG
    i = vngIdHead(Hash_Crc32(k) AND 1023)
    DO WHILE i
        IF vngIdKey(i) = k THEN EXIT DO
        i = vngIdNext(i)
    LOOP
    vnIdAt& = i
END FUNCTION

' The id of the next element on the page (keeps the focus across turns).
FUNCTION vnHid$
    vngSeq = vngSeq + 1
    vngLastHid = "vn" + LTRIM$(STR$(vngSeq))
    vnHid$ = vngLastHid
END FUNCTION

' -1 when this turn takes an event of kind for the widget id; vngVal is then
' its value. A form brings a "set" for each of its widgets.
FUNCTION vnHit% (id AS STRING, kind AS STRING)
    DIM i AS LONG
    vnHit% = 0
    IF vngPhase <> 1 THEN EXIT FUNCTION
    IF vngOff THEN EXIT FUNCTION
    IF vngEvId = id AND vngEvKind = kind THEN vngVal = vngEvVal: vnHit% = -1: EXIT FUNCTION
    IF kind <> "set" THEN EXIT FUNCTION
    FOR i = 1 TO vngFormN
        IF vngFormId(i) = id THEN vngVal = vngFormVal(i): vnHit% = -1: EXIT FUNCTION
    NEXT
END FUNCTION

' The number chosen in a widget of count choices: what the browser sent, or
' chosen. An event can come from any program, so only 0 to count is taken, and
' nothing above 32,767, the largest number the widgets can give back.
FUNCTION vnChoice& (id AS STRING, chosen AS LONG, count AS LONG)
    DIM v AS DOUBLE
    IF chosen <= 32767 THEN vnChoice& = chosen ELSE vnChoice& = 0
    vngChanged = 0: vngEntered = 0
    IF NOT vnHit(id, "set") THEN EXIT FUNCTION
    IF NOT vnIsNumber(vngVal) THEN EXIT FUNCTION
    v = VAL(vngVal)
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
    IF vnHit(id, "enter") THEN
        v = vngVal: vngEntered = -1
    ELSEIF vnHit(id, "set") THEN
        v = vngVal
    END IF
    vngChanged = (v <> value)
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
    DIM p AS LONG, a AS DOUBLE, d AS LONG, w AS _INTEGER64
    s = LTRIM$(STR$(n)): a = ABS(n)
    IF LEN(s) > 16 AND a >= .0001 AND a < 1D+15 THEN
        ' 8.3 comes as 8.300000000000001: 15 digits when they are the same number
        d = 14 - INT(LOG(a) / LOG(10))
        w = INT(a * 10 ^ d + .5)
        s = LTRIM$(STR$(w))
        DO WHILE LEN(s) <= d
            s = "0" + s
        LOOP
        s = LEFT$(s, LEN(s) - d) + "." + RIGHT$(s, d)
        DO WHILE RIGHT$(s, 1) = "0"
            s = LEFT$(s, LEN(s) - 1)
        LOOP
        IF RIGHT$(s, 1) = "." THEN s = LEFT$(s, LEN(s) - 1)
        IF VAL(s) <> a THEN s = LTRIM$(STR$(a))
        IF n < 0 THEN s = "-" + s
    END IF
    p = INSTR(s, "D"): IF p THEN MID$(s, p, 1) = "E" ' 1D-07: a browser knows only E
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

'-------------------------------------------------------------------------------
' The parts of the page
'-------------------------------------------------------------------------------

' A box to tick or a switch: kind is the letter of its name.
FUNCTION vnTick% (kind AS STRING, caption AS STRING, ticked AS LONG, cls AS STRING, more AS STRING)
    DIM id AS STRING, v AS LONG, c AS STRING
    id = vnId$(kind, caption)
    v = ticked <> 0
    IF vnHit(id, "set") THEN v = (vngVal = "1")
    vngChanged = (v <> (ticked <> 0)): vngEntered = 0
    vnTick% = v
    IF vngPhase <> 2 THEN EXIT FUNCTION
    IF v THEN c = " checked"
    vnPutField "<label class='" + cls + "'><input type='checkbox'" + more + " id='" + vnHid$ + "' data-id='" + HtmlText(id) + "' data-k='set'" + c + vnAttr$ + "><span>" + HtmlText(caption) + "</span></label>"
END FUNCTION

' What ViewDisable, ViewPlaceholder, ViewRequired, ViewError, ViewHint and
' ViewSuggest said about the widget being drawn, as attributes; "" as a rule.
FUNCTION vnAttr$
    DIM s AS STRING
    IF vngAsk <> "" THEN s = vngAsk: vngAsk = ""
    IF vngOff THEN s = s + " disabled"
    IF vngPlace <> "" THEN s = s + " placeholder='" + HtmlText(vngPlace) + "'"
    IF vngReq THEN s = s + " required"
    IF vngSug <> "" THEN s = s + " list='" + vngLastHid + "-s'"
    IF vngWrong <> "" THEN s = s + " aria-invalid='true'"
    IF vngWrong <> "" OR vngHint <> "" THEN s = s + " aria-describedby='" + vngLastHid + "-d'"
    vnAttr$ = s
END FUNCTION

' A widget with its hint, error and suggestions below it.
SUB vnPutField (html AS STRING)
    DIM s AS STRING, i AS LONG
    IF vngPhase <> 2 THEN EXIT SUB
    IF vngWrong = "" AND vngHint = "" AND vngSug = "" THEN vnPut html: EXIT SUB
    s = "<div class='vn-with'>" + html
    IF vngWrong <> "" OR vngHint <> "" THEN
        s = s + "<div id='" + vngLastHid + "-d'>"
        IF vngWrong <> "" THEN s = s + "<p class='vn-err'>" + HtmlText(vngWrong) + "</p>"
        IF vngHint <> "" THEN s = s + "<p class='vn-hint'>" + HtmlText(vngHint) + "</p>"
        s = s + "</div>"
    END IF
    IF vngSug <> "" THEN
        s = s + "<datalist id='" + vngLastHid + "-s'>"
        FOR i = 1 TO vnCount(vngSug)
            s = s + "<option value='" + HtmlText(vnPart$(vngSug, i)) + "'></option>"
        NEXT
        s = s + "</datalist>"
    END IF
    vnPut s + "</div>"
END SUB

' Something for the page to do after this turn: "go" to an address of the
' app, "load" another one, "get" a file. It goes the way of the toasts.
SUB vnDo (what AS STRING, value AS STRING)
    IF vngPhase = 0 THEN EXIT SUB
    vngToasts = vngToasts + "<i class='vn-do' hidden data-do='" + what + "' data-v='" + HtmlText(value) + "'></i>"
END SUB

FUNCTION vnPageButton$ (id AS STRING, n AS LONG, last AS LONG, caption AS STRING, word AS STRING, here AS LONG)
    DIM s AS STRING
    s = "<button type='button' class='vn-btn' data-id='" + HtmlText(id) + "' data-k='pick' data-v='" + LTRIM$(STR$(n)) + "'"
    IF word <> "" THEN s = s + " data-w='" + word + "'"
    IF here THEN s = s + " aria-current='page'"
    IF n < 1 OR n > last OR vngOff THEN s = s + " disabled"
    vnPageButton$ = s + ">" + HtmlText(caption) + "</button>"
END FUNCTION

' The first letters of the first two words of a name; a Thai vowel written
' before its consonant is left out.
FUNCTION vnInitials$ (personName AS STRING)
    DIM i AS LONG, n AS LONG, c AS LONG, k AS LONG, r AS STRING, s AS STRING, word AS LONG
    s = LTRIM$(personName): word = -1
    i = 1
    DO WHILE i <= LEN(s) AND n < 2
        c = ASC(s, i)
        k = 1
        IF c >= 194 THEN k = 2
        IF c >= 224 THEN k = 3
        IF c >= 240 THEN k = 4
        IF c = 32 THEN
            word = -1
        ELSEIF word THEN
            IF MID$(s, i, 3) >= "เ" AND MID$(s, i, 3) <= "ไ" AND k = 3 THEN
                word = -1 ' the consonant comes next
            ELSE
                r = r + UCASE$(MID$(s, i, k)): n = n + 1: word = 0
            END IF
        END IF
        i = i + k
    LOOP
    vnInitials$ = r
END FUNCTION

'-------------------------------------------------------------------------------
' Charts
'-------------------------------------------------------------------------------

FUNCTION vnChartAt# (k AS LONG, i AS LONG)
    vnChartAt# = 0
    IF i * 8 <= LEN(vngChartVal(k)) THEN vnChartAt# = CVD(MID$(vngChartVal(k), i * 8 - 7, 8))
END FUNCTION

FUNCTION vnSwatch$ (k AS LONG)
    vnSwatch$ = "<i style='background:var(--c" + LTRIM$(STR$(k)) + ")'></i>"
END FUNCTION

' A place in a chart, 0 to 1000 with one decimal.
FUNCTION vnPx$ (x AS DOUBLE)
    DIM n AS LONG, s AS STRING
    n = INT(ABS(x) * 10 + .5)
    s = LTRIM$(STR$(n \ 10)): IF n MOD 10 THEN s = s + "." + LTRIM$(STR$(n MOD 10))
    IF x < 0 AND n > 0 THEN s = "-" + s
    vnPx$ = s
END FUNCTION

' Lines, areas or bars. The drawing is stretched to the width of the page and
' the words are HTML beside it, so they stay readable on a phone.
FUNCTION vnPlot$ (kind AS STRING, lb() AS STRING, n AS LONG)
    DIM s AS STRING, i AS LONG, k AS LONG, v AS DOUBLE, lo AS DOUBLE, hi AS DOUBLE
    DIM stp AS DOUBLE, ticks AS LONG, t AS STRING, wide AS STRING, d AS LONG, p AS STRING
    DIM x AS DOUBLE, y AS DOUBLE, y0 AS DOUBLE, w AS DOUBLE, cnt AS LONG, every AS LONG, col AS STRING
    lo = 1D+300: hi = -1D+300
    FOR k = 1 TO vngChartN
        FOR i = 1 TO LEN(vngChartVal(k)) \ 8
            v = vnChartAt(k, i)
            IF v < lo THEN lo = v
            IF v > hi THEN hi = v
        NEXT
    NEXT
    IF kind <> "line" THEN ' these stand on 0
        IF lo > 0 THEN lo = 0
        IF hi < 0 THEN hi = 0
    END IF
    IF hi - lo <= ABS(hi) * 1D-9 THEN ' all the same
        v = ABS(hi) * .1: IF v < 1D-90 THEN v = 1
        IF kind = "line" THEN lo = lo - v
        hi = hi + v
    END IF
    stp = vnNice((hi - lo) / 4)
    lo = INT(lo / stp + 1D-9) * stp
    ticks = -INT(-(hi - lo) / stp + 1D-9)
    hi = lo + ticks * stp
    d = 0: IF stp < 1 THEN d = -INT(LOG(stp) / LOG(10) + 1D-9)
    IF stp < 1 AND INT(stp * 10 ^ d + .5) <> stp * 10 ^ d THEN d = d + 1
    IF stp >= 1 AND stp <> INT(stp) THEN d = 1

    s = "<div class='vn-plot'><div class='vn-ys' aria-hidden='true'>"
    FOR i = 0 TO ticks
        t = vnFixed$(lo + i * stp, d)
        IF LEN(t) > LEN(wide) THEN wide = t
        s = s + "<span style='bottom:" + vnPx$(i * 100 / ticks) + "%'>" + t + "</span>"
    NEXT
    s = s + "<b>" + wide + "</b></div><div class='vn-draw'><svg viewBox='0 0 1000 1000' preserveAspectRatio='none' aria-hidden='true'>"
    FOR i = 0 TO ticks
        y = 1000 - i * 1000 / ticks
        s = s + "<path d='M0 " + vnPx$(y) + "H1000' style='stroke:var(--line)'/>"
    NEXT
    y0 = 1000 + lo / (hi - lo) * 1000 ' where 0 is
    IF y0 < 0 THEN y0 = 0
    IF y0 > 1000 THEN y0 = 1000
    w = 1000 / n
    FOR k = 1 TO vngChartN
        cnt = LEN(vngChartVal(k)) \ 8: p = ""
        col = "var(--c" + LTRIM$(STR$(k)) + ")"
        FOR i = 1 TO cnt
            y = 1000 - (vnChartAt(k, i) - lo) / (hi - lo) * 1000
            IF kind = "bar" THEN
                x = w * .7 / vngChartN: IF x > 60 THEN x = 60
                v = (i - .5) * w - x * vngChartN / 2 + (k - 1) * x
                IF y < y0 THEN t = vnPx$(y) + "V" + vnPx$(y0) ELSE t = vnPx$(y0) + "V" + vnPx$(y)
                p = p + "M" + vnPx$(v) + " " + t + "H" + vnPx$(v + x * .94) + "V" + LEFT$(t, INSTR(t, "V") - 1) + "Z"
            ELSE
                IF i = 1 THEN p = "M" ELSE p = p + "L"
                p = p + vnPx$((i - .5) * w) + " " + vnPx$(y)
            END IF
        NEXT
        IF cnt = 0 THEN
            ' nothing to draw
        ELSEIF kind = "bar" THEN
            s = s + "<path d='" + p + "' style='fill:" + col + "'/>"
        ELSE
            IF kind = "area" THEN s = s + "<path d='" + p + "L" + vnPx$((cnt - .5) * w) + " " + vnPx$(y0) + "H" + vnPx$(w / 2) + "Z' style='fill:" + col + ";opacity:.14'/>"
            s = s + "<path d='" + p + "' style='stroke:" + col + ";stroke-width:2px'/>"
            IF n <= 24 THEN ' a dot is a line without length and with round ends
                s = s + "<path d='"
                FOR i = 1 TO cnt
                    y = 1000 - (vnChartAt(k, i) - lo) / (hi - lo) * 1000
                    s = s + "M" + vnPx$((i - .5) * w) + " " + vnPx$(y) + "h.01"
                NEXT
                s = s + "' style='stroke:" + col + ";stroke-width:8px;stroke-linecap:round'/>"
            END IF
        END IF
    NEXT
    s = s + "<path d='M0 " + vnPx$(y0) + "H1000' style='stroke:var(--muted)'/></svg>"
    IF n <= 400 THEN
        FOR i = 1 TO n
            t = lb(i)
            FOR k = 1 TO vngChartN
                IF i * 8 <= LEN(vngChartVal(k)) THEN
                    t = t + CHR$(10)
                    IF vngChartName(k) <> "" THEN t = t + vngChartName(k) + ": "
                    t = t + vnShow$(vnChartAt(k, i))
                END IF
            NEXT
            s = s + "<u style='left:" + vnNum$(INT((i - 1) * 10000 / n) / 100) + "%;width:" + vnNum$(INT(10000 / n) / 100) + "%' data-tip='" + HtmlText(t) + "'></u>"
        NEXT
    END IF
    s = s + "</div><div class='vn-xs' aria-hidden='true'>"
    ' not more than 12 labels, each in the middle of the points it is for
    every = (n + 11) \ 12
    FOR i = 1 TO n STEP every
        k = every: IF i + k - 1 > n THEN k = n - i + 1
        s = s + "<span"
        IF k <> every OR every > 1 THEN s = s + " style='flex-grow:" + LTRIM$(STR$(k)) + "'"
        s = s + ">" + HtmlText(lb(i + (k - 1) \ 2)) + "</span>"
    NEXT
    vnPlot$ = s + "</div></div>"
END FUNCTION

' 1, 2, 2.5 or 5 times a power of 10, the first that is not below x.
FUNCTION vnNice# (x AS DOUBLE)
    DIM m AS DOUBLE, f AS DOUBLE
    m = 10 ^ INT(LOG(x) / LOG(10))
    f = x / m - 1D-9
    SELECT CASE f
        CASE IS <= 1: vnNice# = m
        CASE IS <= 2: vnNice# = 2 * m
        CASE IS <= 2.5: vnNice# = 2.5 * m
        CASE IS <= 5: vnNice# = 5 * m
        CASE ELSE: vnNice# = 10 * m
    END SELECT
END FUNCTION

' The parts of a pie with their names, numbers and shares; what is after the
' seventh of more than eight is one part.
FUNCTION vnPie$ (lb() AS STRING, n AS LONG)
    DIM s AS STRING, lg AS STRING, i AS LONG, k AS LONG, total AS DOUBLE, v AS DOUBLE, parts AS LONG
    DIM a AS DOUBLE, b AS DOUBLE, t AS STRING, share AS STRING, tip AS STRING
    FOR i = 1 TO n
        IF vnChartAt(1, i) > 0 THEN total = total + vnChartAt(1, i)
    NEXT
    IF total <= 0 THEN vnPie$ = "<p class='vn-note' data-wt='none'>Nothing found</p>": EXIT FUNCTION
    parts = n: IF n > 8 THEN parts = 8
    s = "<div class='vn-pie'><svg viewBox='-100 -100 200 200' aria-hidden='true'>"
    FOR k = 1 TO parts
        v = vnChartAt(1, k): t = lb(k)
        IF v < 0 THEN v = 0
        IF k = 8 AND n > 8 THEN
            t = "Other": IF vngLang = "th" THEN t = "อื่นๆ"
            FOR i = 9 TO n
                IF vnChartAt(1, i) > 0 THEN v = v + vnChartAt(1, i)
            NEXT
        END IF
        b = a + v / total
        share = vnShow$(INT(v / total * 1000 + .5) / 10) + "%"
        tip = "' data-tip='" + HtmlText(t + CHR$(10) + vnShow$(v) + " (" + share + ")") + "'"
        IF v / total > .9999 THEN
            s = s + "<circle r='98' style='fill:var(--c" + LTRIM$(STR$(k)) + ")" + tip + "/>"
        ELSEIF v > 0 THEN
            s = s + "<path d='M0 0L" + vnPx$(98 * SIN(a * 6.283185307179586#)) + " " + vnPx$(-98 * COS(a * 6.283185307179586#)) + "A98 98 0 " + _IIF(b - a > .5, "1", "0") + " 1 "
            s = s + vnPx$(98 * SIN(b * 6.283185307179586#)) + " " + vnPx$(-98 * COS(b * 6.283185307179586#)) + "Z' style='fill:var(--c" + LTRIM$(STR$(k)) + ");stroke:var(--card);stroke-width:2px" + tip + "/>"
        END IF
        a = b
        lg = lg + "<li>" + vnSwatch$(k) + HtmlText(t) + " <b>" + vnShow$(v) + "</b> (" + share + ")</li>"
    NEXT
    vnPie$ = s + "</svg><ul class='vn-legend'>" + lg + "</ul></div>"
END FUNCTION

' A number to read: 1,234,567.5 (up to 4 decimals; very large and very small
' ones as the computer writes them).
FUNCTION vnShow$ (v AS DOUBLE)
    DIM s AS STRING
    IF ABS(v) >= 1D+15 OR (v <> 0 AND ABS(v) < .0001) THEN vnShow$ = vnNum$(v): EXIT FUNCTION
    s = vnFixed$(v, 4)
    DO WHILE RIGHT$(s, 1) = "0"
        s = LEFT$(s, LEN(s) - 1)
    LOOP
    IF RIGHT$(s, 1) = "." THEN s = LEFT$(s, LEN(s) - 1)
    vnShow$ = s
END FUNCTION

' v with d decimals and a comma after every thousand.
FUNCTION vnFixed$ (v AS DOUBLE, d AS LONG)
    DIM s AS STRING, n AS _INTEGER64, r AS STRING, a AS DOUBLE
    a = ABS(v)
    IF d > 15 OR a * 10 ^ d >= 9D+17 THEN vnFixed$ = vnNum$(v): EXIT FUNCTION
    n = INT(a * 10 ^ d + .5)
    s = LTRIM$(STR$(n))
    DO WHILE LEN(s) <= d
        s = "0" + s
    LOOP
    IF d > 0 THEN r = "." + RIGHT$(s, d): s = LEFT$(s, LEN(s) - d)
    DO WHILE LEN(s) > 3
        r = "," + RIGHT$(s, 3) + r: s = LEFT$(s, LEN(s) - 3)
    LOOP
    r = s + r
    IF v < 0 AND n > 0 THEN r = "-" + r
    vnFixed$ = r
END FUNCTION

'-------------------------------------------------------------------------------
' Addresses, visitors and files
'-------------------------------------------------------------------------------

' -1 when path is like pattern (/orders/:id); what the : parts took is kept
' for ViewParam when keep is not 0.
FUNCTION vnMatch% (pattern AS STRING, path AS STRING, keep AS LONG)
    DIM p AS LONG, q AS LONG, a AS LONG, b AS LONG, x AS STRING, y AS STRING
    vnMatch% = 0
    IF LEFT$(pattern, 1) <> "/" OR LEFT$(path, 1) <> "/" THEN EXIT FUNCTION
    p = 2: a = 2
    DO
        q = INSTR(p, pattern, "/"): IF q = 0 THEN q = LEN(pattern) + 1
        b = INSTR(a, path, "/"): IF b = 0 THEN b = LEN(path) + 1
        x = MID$(pattern, p, q - p): y = vnUtf8$(UrlDecode(MID$(path, a, b - a), 0))
        IF LEFT$(x, 1) = ":" THEN
            IF y = "" THEN EXIT FUNCTION
            IF keep THEN vnBagSet vngParams, MID$(x, 2), y
        ELSEIF UrlDecode(x, 0) <> y THEN
            EXIT FUNCTION
        END IF
        p = q + 1: a = b + 1
        IF p > LEN(pattern) + 1 OR a > LEN(path) + 1 THEN EXIT DO
    LOOP
    vnMatch% = (p > LEN(pattern) + 1) AND (a > LEN(path) + 1)
END FUNCTION

' An address without its query and without a / at the end.
FUNCTION vnPathOnly$ (address AS STRING)
    DIM s AS STRING
    s = LEFT$(address, INSTR(address + "?", "?") - 1)
    s = LEFT$(s, INSTR(s + "#", "#") - 1)
    IF LEN(s) > 1 AND RIGHT$(s, 1) = "/" THEN s = LEFT$(s, LEN(s) - 1)
    vnPathOnly$ = s
END FUNCTION

' -1 when address is one of the view: "/" or one of ViewAddPage.
FUNCTION vnIsPage% (address AS STRING)
    DIM i AS LONG, p AS STRING
    vnIsPage% = 0
    IF LEN(address) > 2000 THEN EXIT FUNCTION
    p = vnPathOnly$(address)
    IF p = "/" THEN vnIsPage% = -1: EXIT FUNCTION
    FOR i = 1 TO vngPageN
        IF vnMatch(vngPageAt(i), p, 0) THEN vnIsPage% = -1: EXIT FUNCTION
    NEXT
END FUNCTION

' address, or "" when a browser would run it as a program (javascript:).
FUNCTION vnSafeUrl$ (address AS STRING)
    DIM s AS STRING, i AS LONG, c AS LONG
    ' a browser does not see the blanks and line ends in it
    FOR i = 1 TO LEN(address)
        c = ASC(address, i)
        IF c > 32 THEN s = s + CHR$(c)
        IF LEN(s) >= 12 THEN EXIT FOR
    NEXT
    s = LCASE$(s)
    vnSafeUrl$ = address
    IF LEFT$(s, 11) = "javascript:" OR LEFT$(s, 9) = "vbscript:" THEN vnSafeUrl$ = ""
    IF LEFT$(s, 5) = "data:" THEN vnSafeUrl$ = ""
END FUNCTION

' A link: to a page of the view without loading it again.
FUNCTION vnAnchor$ (text AS STRING, address AS STRING)
    DIM u AS STRING
    u = vnSafeUrl$(address): IF u = "" THEN u = "#"
    IF vnIsPage(u) THEN
        vnAnchor$ = "<a data-go href='" + HtmlText(u) + "'>" + HtmlText(text) + "</a>"
    ELSE
        vnAnchor$ = "<a href='" + HtmlText(u) + "'>" + HtmlText(text) + "</a>"
    END IF
END FUNCTION

' The address a browser finds source at: a file gets one that nobody can
' guess, anything else is an address already. "" when it is not there.
FUNCTION vnSource$ (source AS STRING)
    DIM i AS LONG, s AS STRING
    vnSource$ = ""
    IF source = "" THEN EXIT FUNCTION
    s = LCASE$(LEFT$(source, 8))
    IF LEFT$(s, 7) = "http://" OR s = "https://" THEN vnSource$ = source: EXIT FUNCTION
    IF LEFT$(s, 5) = "data:" THEN vnSource$ = source: EXIT FUNCTION
    IF NOT _FILEEXISTS(source) THEN
        IF LEFT$(source, 1) = "/" THEN vnSource$ = source
        EXIT FUNCTION
    END IF
    FOR i = 1 TO vngMediaN
        IF vngMediaFile(i) = source THEN EXIT FOR
    NEXT
    IF i > vngMediaN THEN
        IF i > UBOUND(vngMediaFile) THEN
            REDIM _PRESERVE vngMediaFile(1 TO i * 2) AS STRING, vngMediaKey(1 TO i * 2) AS STRING
        END IF
        vngMediaN = i: vngMediaFile(i) = source: vngMediaKey(i) = RandomToken(16)
    END IF
    vnSource$ = "/_vn/media/" + vngMediaKey(i)
END FUNCTION

' Answers GET /_vn/media/<key>: the file, or the part of it a player asks for.
' ReplyFile of webnest would read a whole film for every part; here only the part
' is read.
SUB vnGiveMedia (fileKey AS STRING)
    DIM i AS LONG, f AS LONG, size AS _INTEGER64, a AS _INTEGER64, b AS _INTEGER64, h AS STRING, p AS LONG, s AS STRING
    FOR i = 1 TO vngMediaN
        IF vngMediaKey(i) = fileKey THEN EXIT FOR
    NEXT
    IF i > vngMediaN THEN ReplyStatus 404: EXIT SUB
    IF NOT _FILEEXISTS(vngMediaFile(i)) THEN ReplyStatus 404: EXIT SUB
    f = FREEFILE
    OPEN vngMediaFile(i) FOR BINARY ACCESS READ AS #f
    size = LOF(f): a = 0: b = size - 1
    h = LCASE$(RequestHeader("range"))
    p = INSTR(h, "-")
    ' one range, bytes=a-b, bytes=a- or bytes=-n; anything else gets it all
    IF LEFT$(h, 6) = "bytes=" AND p > 0 AND LEN(h) < 40 AND INSTR(h, ",") = 0 AND size > 0 THEN
        IF p = 7 THEN
            a = size - vnWhole(MID$(h, 8)): IF a < 0 THEN a = 0
        ELSE
            a = vnWhole(MID$(h, 7, p - 7))
            IF MID$(h, p + 1) <> "" THEN b = vnWhole(MID$(h, p + 1))
        END IF
        IF b >= size THEN b = size - 1
        IF a < 0 OR a >= size OR b < a THEN
            CLOSE #f
            SetHeader "Content-Range", "bytes */" + LTRIM$(STR$(size))
            ReplyStatus 416, "Range Not Satisfiable": EXIT SUB
        END IF
        IF b - a >= 4194304 THEN b = a + 4194303 ' the player asks for the rest
        SetStatus 206
        SetHeader "Content-Range", "bytes " + LTRIM$(STR$(a)) + "-" + LTRIM$(STR$(b)) + "/" + LTRIM$(STR$(size))
    END IF
    s = SPACE$(b - a + 1)
    IF LEN(s) > 0 THEN GET #f, a + 1, s
    CLOSE #f
    SetHeader "Accept-Ranges", "bytes"
    SetHeader "Cache-Control", "no-cache"
    SetHeader "X-Content-Type-Options", "nosniff"
    ' an SVG opened by itself must not run a script here
    SetHeader "Content-Security-Policy", "default-src 'none'; style-src 'unsafe-inline'; sandbox"
    Reply s, MimeType(vngMediaFile(i))
END SUB

' Forgets the files of ViewDownload after their minute.
SUB vnOldFiles
    DIM i AS LONG, t AS DOUBLE
    FOR i = 1 TO vngGiveN
        t = TIMER(.001) - vngGiveAt(i): IF t < 0 THEN t = t + 86400
        IF t > 60 THEN vngGiveKey(i) = "": vngGiveData(i) = ""
    NEXT
END SUB

' Answers GET /_vn/file/<key>: what ViewDownload keeps.
SUB vnGiveFile (fileKey AS STRING)
    DIM i AS LONG
    vnOldFiles
    FOR i = 1 TO vngGiveN
        IF vngGiveKey(i) = fileKey AND fileKey <> "" THEN
            SetHeader "Content-Disposition", "attachment; filename*=UTF-8''" + UrlEncode(vngGiveName(i))
            SetHeader "Cache-Control", "no-store"
            SetHeader "X-Content-Type-Options", "nosniff"
            Reply vngGiveData(i), vngGiveType(i)
            EXIT SUB
        END IF
    NEXT
    ReplyStatus 404
END SUB

' The last part of a path, without the signs a file name may not have.
FUNCTION vnFileName$ (path AS STRING)
    DIM i AS LONG, c AS LONG, s AS STRING, dot AS LONG, b AS STRING
    FOR i = 1 TO LEN(path)
        c = ASC(path, i)
        IF c = 47 OR c = 92 THEN
            s = ""
        ELSEIF c >= 32 AND c <> 127 AND INSTR("<>:|?*" + CHR$(34), CHR$(c)) = 0 THEN
            s = s + CHR$(c)
        END IF
    NEXT
    s = LTRIM$(s)
    DO WHILE RIGHT$(s, 1) = "." OR RIGHT$(s, 1) = " "
        s = LEFT$(s, LEN(s) - 1)
    LOOP
    DO WHILE LEFT$(s, 1) = "."
        s = MID$(s, 2)
    LOOP
    dot = _INSTRREV(s, ".")
    IF LEN(s) > 200 THEN
        b = "": IF dot > 0 AND LEN(s) - dot < 12 THEN b = MID$(s, dot)
        s = LEFT$(s, 180)
        ' no part of a letter at the end
        DO WHILE LEN(s) > 0
            c = ASC(s, LEN(s))
            IF c < 128 THEN EXIT DO
            s = LEFT$(s, LEN(s) - 1)
            IF c >= 192 THEN EXIT DO
        LOOP
        s = s + b
    END IF
    ' names Windows keeps for devices
    b = UCASE$(LEFT$(s, INSTR(s + ".", ".") - 1))
    IF INSTR("|CON|PRN|AUX|NUL|", "|" + b + "|") > 0 OR ((LEFT$(b, 3) = "COM" OR LEFT$(b, 3) = "LPT") AND LEN(b) = 4) THEN s = "_" + s
    IF s = "" THEN s = "file"
    vnFileName$ = vnUtf8$(s)
END FUNCTION

' s with ? for every byte that is not UTF-8: a browser closes the connection
' over a text that is wrong, so what a visitor sends is not passed on as it is.
FUNCTION vnUtf8$ (s AS STRING)
    DIM i AS LONG, k AS LONG, c AS LONG, more AS LONG, t AS STRING, low AS LONG, high AS LONG
    t = s: i = 1
    DO WHILE i <= LEN(t)
        c = ASC(t, i): more = 0: low = 128: high = 191
        IF c >= 128 THEN
            SELECT CASE c
                CASE 194 TO 223: more = 1
                CASE 224 TO 239: more = 2: IF c = 224 THEN low = 160
                    IF c = 237 THEN high = 159
                CASE 240 TO 244: more = 3: IF c = 240 THEN low = 144
                    IF c = 244 THEN high = 143
            END SELECT
            IF more = 0 OR i + more > LEN(t) THEN
                more = 0: ASC(t, i) = 63
            ELSE
                FOR k = 1 TO more
                    c = ASC(t, i + k)
                    IF c < low OR c > high THEN ASC(t, i) = 63: more = 0: EXIT FOR
                    low = 128: high = 191
                NEXT
            END IF
        END IF
        i = i + more + 1
    LOOP
    vnUtf8$ = t
END FUNCTION

' The visitor of the cookie of the request; "" when there is none.
FUNCTION vnWhoAsks$
    DIM s AS STRING, i AS LONG
    vnWhoAsks$ = ""
    s = Cookie("vn_visitor")
    IF LEN(s) <> 22 THEN EXIT FUNCTION
    FOR i = 1 TO 22
        IF INSTR("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_", MID$(s, i, 1)) = 0 THEN EXIT FUNCTION
    NEXT
    vnWhoAsks$ = s
END FUNCTION

' The place of the values of visitor who; 0 when there is none and make is 0.
' With 10,000 of them the one not used for longest makes room.
FUNCTION vnVisitor& (who AS STRING, make AS LONG)
    DIM i AS LONG, k AS LONG
    vngVisUse = vngVisUse + 1
    IF vngVisLast > 0 THEN IF vngVisId(vngVisLast) = who THEN vngVisAt(vngVisLast) = vngVisUse: vnVisitor& = vngVisLast: EXIT FUNCTION
    vnVisitor& = 0
    FOR i = 1 TO vngVisN
        IF vngVisId(i) = who THEN vngVisAt(i) = vngVisUse: vngVisLast = i: vnVisitor& = i: EXIT FUNCTION
    NEXT
    IF NOT make THEN EXIT FUNCTION
    IF vngVisN < 10000 THEN
        IF vngVisN >= UBOUND(vngVisId) THEN
            i = vngVisN * 2: IF i > 10000 THEN i = 10000
            REDIM _PRESERVE vngVisId(1 TO i) AS STRING, vngVisBag(1 TO i) AS STRING, vngVisAt(1 TO i) AS _INTEGER64
        END IF
        vngVisN = vngVisN + 1: k = vngVisN
    ELSE
        k = 1
        FOR i = 2 TO vngVisN
            IF vngVisAt(i) < vngVisAt(k) THEN k = i
        NEXT
    END IF
    vngVisId(k) = who: vngVisBag(k) = "": vngVisAt(k) = vngVisUse: vngVisLast = k
    vnVisitor& = k
END FUNCTION

' Names with values in one string: length (4 bytes), name, length, value.
FUNCTION vnBagGet$ (bag AS STRING, valueName AS STRING, whenMissing AS STRING)
    DIM p AS LONG, n AS LONG, v AS LONG
    vnBagGet$ = whenMissing
    p = 1
    DO WHILE p < LEN(bag)
        n = CVL(MID$(bag, p, 4)): v = CVL(MID$(bag, p + 4 + n, 4))
        IF MID$(bag, p + 4, n) = valueName THEN vnBagGet$ = MID$(bag, p + 8 + n, v): EXIT FUNCTION
        p = p + 8 + n + v
    LOOP
END FUNCTION

SUB vnBagSet (bag AS STRING, valueName AS STRING, value AS STRING)
    DIM p AS LONG, n AS LONG, v AS LONG
    p = 1
    DO WHILE p < LEN(bag)
        n = CVL(MID$(bag, p, 4)): v = CVL(MID$(bag, p + 4 + n, 4))
        IF MID$(bag, p + 4, n) = valueName THEN bag = LEFT$(bag, p - 1) + MID$(bag, p + 8 + n + v): EXIT DO
        p = p + 8 + n + v
    LOOP
    bag = bag + MKL$(LEN(valueName)) + valueName + MKL$(LEN(value)) + value
END SUB

'-------------------------------------------------------------------------------
' Values that came from a page
'-------------------------------------------------------------------------------

' A whole number of up to 15 digits; -1 when s is anything else.
FUNCTION vnWhole# (s AS STRING)
    DIM i AS LONG
    vnWhole# = -1
    IF LEN(s) = 0 OR LEN(s) > 15 THEN EXIT FUNCTION
    FOR i = 1 TO LEN(s)
        IF ASC(s, i) < 48 OR ASC(s, i) > 57 THEN EXIT FUNCTION
    NEXT
    vnWhole# = VAL(s)
END FUNCTION

' The numbers of 1 to count that are in list, once each and in order: "1,3".
FUNCTION vnPicks$ (list AS STRING, count AS LONG)
    DIM i AS LONG, r AS STRING
    IF list = "" THEN vnPicks$ = "": EXIT FUNCTION
    FOR i = 1 TO count
        IF ViewPicked(list, i) THEN r = r + "," + LTRIM$(STR$(i))
    NEXT
    vnPicks$ = MID$(r, 2)
END FUNCTION

' Up to 100 tags, none empty, twice or longer than 400 bytes.
FUNCTION vnTagList$ (list AS STRING)
    DIM k AS LONG, n AS LONG, t AS STRING, r AS STRING, p AS LONG, q AS LONG
    p = 1
    DO WHILE p <= LEN(list) AND n < 100
        q = INSTR(p, list, "|"): IF q = 0 THEN q = LEN(list) + 1
        t = MID$(list, p, q - p): p = q + 1
        IF LEN(t) <= 400 THEN
            FOR k = 1 TO LEN(t)
                IF ASC(t, k) < 32 THEN MID$(t, k, 1) = " "
            NEXT
            t = LTRIM$(RTRIM$(t))
            IF t <> "" AND INSTR(r + "|", "|" + t + "|") = 0 THEN r = r + "|" + t: n = n + 1
        END IF
    LOOP
    vnTagList$ = MID$(r, 2)
END FUNCTION

' -1 when s is two numbers with a comma between them.
FUNCTION vnIsRange% (s AS STRING)
    DIM p AS LONG
    vnIsRange% = 0
    p = INSTR(s, ",")
    IF p = 0 THEN EXIT FUNCTION
    IF vnIsNumber(LEFT$(s, p - 1)) THEN vnIsRange% = vnIsNumber(MID$(s, p + 1))
END FUNCTION

' The two numbers of a range between low and high, the lower one first.
FUNCTION vnBetween$ (s AS STRING, low AS DOUBLE, high AS DOUBLE)
    DIM a AS DOUBLE, b AS DOUBLE
    a = low: b = high
    IF vnIsRange(s) THEN a = ViewLow(s): b = ViewHigh(s)
    IF a > b THEN SWAP a, b
    IF a < low THEN a = low
    IF a > high THEN a = high
    IF b < low THEN b = low
    IF b > high THEN b = high
    vnBetween$ = vnNum$(a) + "," + vnNum$(b)
END FUNCTION

' The value of an option of a list such as "sort|pages:20"; "1" when it has
' none, "" when it is not there.
FUNCTION vnOption$ (options AS STRING, optName AS STRING)
    DIM i AS LONG, o AS STRING
    vnOption$ = ""
    FOR i = 1 TO vnCount(options)
        o = vnPart$(options, i)
        IF LCASE$(LTRIM$(RTRIM$(o))) = optName THEN vnOption$ = "1"
        IF LCASE$(LEFT$(o, LEN(optName) + 1)) = optName + ":" THEN vnOption$ = MID$(o, LEN(optName) + 2)
    NEXT
END FUNCTION

' "a,b" as "a|b".
FUNCTION vnCommas$ (list AS STRING)
    DIM s AS STRING, i AS LONG
    s = list
    FOR i = 1 TO LEN(s)
        IF ASC(s, i) = 44 THEN MID$(s, i, 1) = "|"
    NEXT
    vnCommas$ = s
END FUNCTION

' The parts of list, separated by |, into items.
SUB vnSplit (list AS STRING, items() AS STRING)
    DIM p AS LONG, q AS LONG, i AS LONG
    p = 1: i = LBOUND(items)
    DO WHILE p <= LEN(list) AND i <= UBOUND(items)
        q = INSTR(p, list, "|"): IF q = 0 THEN q = LEN(list) + 1
        items(i) = MID$(list, p, q - p)
        i = i + 1: p = q + 1
    LOOP
END SUB

' The key at the end of "ctrl+shift+s"; "ctrl++" is the key +.
FUNCTION vnLastKey$ (keys AS STRING)
    IF RIGHT$(keys, 1) = "+" THEN vnLastKey$ = "+" ELSE vnLastKey$ = MID$(keys, _INSTRREV(keys, "+") + 1)
END FUNCTION

' -1 when s can be a colour in CSS and nothing more.
FUNCTION vnIsColor% (s AS STRING)
    DIM i AS LONG
    vnIsColor% = 0
    IF s = "" OR LEN(s) > 60 THEN EXIT FUNCTION
    FOR i = 1 TO LEN(s)
        IF INSTR("abcdefghijklmnopqrstuvwxyz0123456789#(),.% -/", LCASE$(MID$(s, i, 1))) = 0 THEN EXIT FUNCTION
    NEXT
    vnIsColor% = -1
END FUNCTION

' Black or white, whichever is easier to read on a colour: #rgb or #rrggbb
' (white on any other). The contrast is that of WCAG 2.
FUNCTION vnInk$ (css AS STRING)
    DIM s AS STRING, i AS LONG, v AS DOUBLE, l AS DOUBLE
    vnInk$ = "#fff"
    s = LCASE$(css)
    IF LEFT$(s, 1) <> "#" THEN EXIT FUNCTION
    IF LEN(s) = 4 THEN s = "#" + MID$(s, 2, 1) + MID$(s, 2, 1) + MID$(s, 3, 1) + MID$(s, 3, 1) + MID$(s, 4, 1) + MID$(s, 4, 1)
    IF LEN(s) <> 7 THEN EXIT FUNCTION
    FOR i = 2 TO 7
        IF INSTR("0123456789abcdef", MID$(s, i, 1)) = 0 THEN EXIT FUNCTION
    NEXT
    FOR i = 0 TO 2
        v = VAL("&H" + MID$(s, 2 + i * 2, 2)) / 255
        IF v <= .04045 THEN v = v / 12.92 ELSE v = ((v + .055) / 1.055) ^ 2.4
        l = l + v * VAL(MID$("0.21260.71520.0722", i * 6 + 1, 6))
    NEXT
    IF (l + .05) / .05 > 1.05 / (l + .05) THEN vnInk$ = "#111"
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
    s = "<!DOCTYPE html><html lang='" + HtmlText(vngLang) + "' data-theme='" + HtmlText(vngTheme) + "'><head><meta charset='utf-8'>"
    s = s + "<meta name='viewport' content='width=device-width, initial-scale=1'><title>" + HtmlText(vngTitle) + "</title>"
    IF vngPageCss = "" THEN vngPageCss = vnCss$: vngPageJs = vnScript$
    s = s + "<style>" + vngPageCss + "</style></head><body><main id='vn-root'" + _IIF(vngJsOwn <> "", " data-whole='1'", "") + " style='max-width:" + LTRIM$(STR$(vngWidth)) + "px'>" + CHR$(10)
    s = s + body + "</main><div id='vn-toasts' popover='manual' role='status'></div><div id='vn-off' role='status'></div><script>" + vngPageJs + "</script>"
    IF vngJsOwn <> "" THEN s = s + "<script>" + vnNoEnd$(vngJsOwn) + "</script>"
    s = s + "</body></html>"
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
    ' a table in pages is not shown with all its rows before the script has them
    s = s + "html:not([data-on]) .vn-table[data-size] tbody{display:none}"
    ' the colours of charts, then widget by widget
    s = s + ":root{--c1:#257de0;--c2:#f47230;--c3:#00b894;--c4:#f2a600;--c5:#ee7fac;--c6:#008a17;--c7:#6a4ce2;--c8:#ec4647}"
    s = s + "[data-theme=dark]{color-scheme:dark;--c1:#338ced;--c2:#e76624;--c3:#00a888;--c4:#d28e05;--c5:#e24d8b;--c6:#0aac23;--c7:#9887ef;--c8:#eb6263}"
    s = s + "[hidden]{display:none!important}.vn-sr{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%);white-space:nowrap}"
    s = s + "main,.vn-toast,.vn-modal{overflow-wrap:break-word}button:focus-visible,summary:focus-visible,a:focus-visible,[data-row]:focus-visible{outline:2px solid var(--accent);outline-offset:-2px}:disabled{opacity:.55;cursor:not-allowed!important}"
    s = s + "#vn-toasts{left:auto;top:auto;margin:0;padding:0;border:0;background:none;overflow:visible}#vn-toasts[popover]:not(:popover-open){display:none}"
    s = s + "#vn-off{display:none;position:fixed;left:0;right:0;top:0;z-index:20;padding:8px 16px;text-align:center;background:var(--danger);color:#fff}.vn-offline #vn-off{display:block}"
    s = s + ".vn-hint,.vn-err{font-size:.86em;margin:-8px 0 12px;color:var(--muted)}.vn-err{color:var(--danger)}[data-theme=dark] .vn-err{color:#ff8f8f}[aria-invalid=true]{border-color:var(--danger)}"
    s = s + ".vn-switch input{appearance:none;flex:none;margin:0;width:40px;height:22px;padding:0;border-radius:11px;background:var(--line);border:1px solid var(--muted);position:relative;cursor:pointer;transition:background .15s}"
    s = s + ".vn-switch input:before{content:'';position:absolute;left:2px;top:2px;width:16px;height:16px;border-radius:50%;background:var(--muted);transition:left .15s}.vn-switch input:checked{background:var(--accent);border-color:var(--accent)}.vn-switch input:checked:before{left:20px;background:var(--accent-fg)}"
    s = s + ".vn-check input[type=checkbox],.vn-radio input{flex:none}.vn-many label{display:inline-flex;gap:6px;align-items:center;margin:0 16px 4px 0;cursor:pointer}"
    s = s + ".vn-rate div{display:flex}.vn-rate label{margin:0;font-size:1.6em;line-height:1.1;padding:0 2px;color:var(--line)}.vn-rate label.vn-on{color:var(--warn)}.vn-rate input{position:absolute;opacity:0;width:1px}.vn-rate label:focus-within{outline:2px solid var(--accent);border-radius:6px}.vn-rate div:hover label{color:var(--warn)}.vn-rate label:hover~label{color:var(--line)!important}"
    s = s + ".vn-tags{margin:0 0 12px}.vn-tags>span,.vn-two>span{display:block;font-size:.88em;color:var(--muted);margin-bottom:4px}.vn-tags>div{display:flex;flex-wrap:wrap;gap:6px;align-items:center;border:1px solid var(--line);border-radius:8px;background:var(--card);padding:5px 8px}.vn-tags ul{display:contents;list-style:none}.vn-tags li{display:inline-flex;align-items:center;gap:4px;background:var(--sel);border-radius:6px;padding:2px 4px 2px 10px;max-width:100%}.vn-tags li button{border:0;background:none;color:inherit;font:inherit;cursor:pointer;min-width:24px}.vn-tags input{flex:1 1 90px;width:90px;border:0;padding:4px;outline:0!important}.vn-tags>div:focus-within{outline:2px solid var(--accent);outline-offset:-1px}"
    s = s + ".vn-two{margin:0 0 12px}.vn-two>div{position:relative;height:26px}.vn-two>div:before{content:'';position:absolute;left:0;right:0;top:11px;height:4px;border-radius:2px;background:var(--line)}.vn-two input{position:absolute;inset:0;height:26px;margin:0;appearance:none;pointer-events:none}.vn-two input::-webkit-slider-thumb{appearance:none;pointer-events:auto;width:18px;height:18px;border-radius:50%;background:var(--accent);border:2px solid var(--card);cursor:pointer}.vn-two input::-moz-range-thumb{pointer-events:auto;width:16px;height:16px;border-radius:50%;background:var(--accent);border:2px solid var(--card);cursor:pointer}"
    s = s + ".vn-tabs{display:flex;gap:4px;overflow-x:auto;border-bottom:1px solid var(--line);margin:0 0 16px}.vn-tabs button{font:inherit;color:var(--muted);background:none;border:0;border-bottom:2px solid transparent;padding:8px 14px;cursor:pointer;white-space:nowrap}.vn-tabs [aria-selected=true]{color:var(--fg);border-color:var(--accent);font-weight:600}"
    s = s + ".vn-details{border:1px solid var(--line);border-radius:10px;background:var(--card);margin:0 0 12px;padding:0 16px}.vn-details>summary{padding:10px 0;cursor:pointer;font-weight:600}.vn-details[open]{padding-bottom:8px}"
    s = s + ".vn-modal{color:var(--fg);background:var(--card);border:1px solid var(--line);border-radius:14px;padding:20px;width:min(560px,calc(100vw - 32px));max-height:calc(100dvh - 32px);overflow:auto;box-shadow:0 12px 40px rgba(0,0,0,.35)}.vn-modal::backdrop{background:rgba(0,0,0,.45)}.vn-modal>h3{padding-right:36px}.vn-ask{width:min(400px,calc(100vw - 32px))}.vn-ask .vn-row{justify-content:flex-end;margin:16px 0 0}.vn-ask .vn-btn{margin:0}"
    s = s + ".vn-x{position:absolute;right:12px;top:12px;width:36px;height:36px;border:0;border-radius:8px;background:none;color:var(--muted);font-size:1.4em;line-height:1;cursor:pointer}.vn-x:hover{background:var(--sel)}"
    s = s + ".vn-grid{display:grid;gap:12px;margin:0 0 16px}.vn-grid>*{min-width:0}#vn-root .vn-grid>*{margin:0}"
    s = s + ".vn-with-side body{padding-left:240px}.vn-side{position:fixed;left:0;top:0;bottom:0;width:240px;overflow-y:auto;padding:20px 14px;background:var(--card);border-right:1px solid var(--line)}"
    s = s + ".vn-nav{display:flex;gap:2px;flex-wrap:wrap;margin:0 0 16px}.vn-nav a{color:var(--fg);text-decoration:none;padding:8px 12px;border-radius:8px}.vn-nav a:hover{background:var(--sel)}.vn-nav a[aria-current]{background:var(--sel);font-weight:600}.vn-side .vn-nav{flex-direction:column}"
    s = s + "@media(max-width:760px){.vn-with-side body{padding-left:0}.vn-side{position:static;width:auto;margin:-24px -20px 20px;padding:12px 20px;border-right:0;border-bottom:1px solid var(--line)}.vn-side .vn-nav{flex-direction:row;margin:0}}"
    s = s + ".vn-crumbs ol{list-style:none;display:flex;flex-wrap:wrap;margin:0 0 12px;padding:0;font-size:.9em}.vn-crumbs li+li:before{content:'/';color:var(--muted);margin:0 8px}"
    s = s + ".vn-steps{list-style:none;display:flex;flex-wrap:wrap;gap:8px 20px;margin:0 0 16px;padding:0;color:var(--muted)}.vn-steps li{display:flex;align-items:center;gap:8px}.vn-steps b{flex:none;width:26px;height:26px;border-radius:50%;border:1px solid var(--muted);display:grid;place-items:center;font-size:.85em}.vn-steps [aria-current]{color:var(--fg);font-weight:600}.vn-steps [aria-current] b,.vn-steps .vn-past b{background:var(--accent);border-color:var(--accent);color:var(--accent-fg)}"
    s = s + ".vn-badge{display:inline-block;font-size:.8em;font-weight:600;line-height:1.5;padding:1px 10px;border-radius:99px;border:1px solid var(--accent);margin:0 6px 8px 0}.vn-badge.vn-ok{border-color:var(--ok)}.vn-badge.vn-warn{border-color:var(--warn)}.vn-badge.vn-error{border-color:var(--danger)}.vn-row>.vn-badge,.vn-row>.vn-avatar,.vn-row>.vn-spin{flex:0 0 auto;align-self:center}"
    s = s + ".vn-metric{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:12px 16px;margin:0 0 12px}.vn-metric span,.vn-metric small{display:block;color:var(--muted);font-size:.88em}.vn-metric b{display:block;font-size:1.7em;line-height:1.3}.vn-metric small.vn-ok{color:#006c10}.vn-metric small.vn-error{color:#b52222}[data-theme=dark] .vn-metric small.vn-ok{color:#53c556}[data-theme=dark] .vn-metric small.vn-error{color:#ff8f8f}"
    s = s + ".vn-avatar{display:inline-grid;place-items:center;width:40px;height:40px;border-radius:50%;background:var(--sel);color:var(--fg);font-weight:600;object-fit:cover;margin:0 8px 8px 0;overflow:hidden}"
    s = s + ".vn-figure{margin:0 0 12px}.vn-figure img,.vn-figure video{display:block;max-width:100%;height:auto;border-radius:10px}.vn-figure audio{width:100%}"
    s = s + ".vn-code{position:relative;margin:0 0 12px}.vn-code pre,.vn-md pre{margin:0;overflow-x:auto;overflow-wrap:normal;background:var(--card);border:1px solid var(--line);border-radius:10px;padding:14px 16px;font-size:.88em}.vn-code pre{padding-right:90px}code{font-family:ui-monospace,Consolas,Menlo,'Noto Sans Thai',monospace}.vn-code button{position:absolute;right:8px;top:8px;margin:0;padding:3px 10px;font-size:.85em}"
    s = s + ".vn-md{margin:0 0 12px;overflow-x:auto}.vn-md img{max-width:100%}.vn-md tbody tr{cursor:auto}.vn-md blockquote{margin:0 0 12px;padding-left:14px;border-left:3px solid var(--line);color:var(--muted)}"
    s = s + ".vn-spin{display:flex;align-items:center;gap:10px;margin:0 0 12px;color:var(--muted)}.vn-spin i{width:20px;height:20px;border:3px solid var(--line);border-top-color:var(--accent);border-radius:50%;animation:vnspin .8s linear infinite}@keyframes vnspin{to{transform:rotate(1turn)}}"
    s = s + ".vn-bones{margin:0 0 12px}.vn-bones i{display:block;height:14px;border-radius:7px;background:var(--line);margin:0 0 10px;animation:vnbone 1.4s ease-in-out infinite}.vn-bones i:last-child{width:60%}@keyframes vnbone{50%{opacity:.45}}"
    s = s + ".vn-find{padding:8px;border-bottom:1px solid var(--line);position:sticky;left:0}.vn-turn{display:flex;gap:12px;align-items:center;justify-content:flex-end;padding:8px;border-top:1px solid var(--line);position:sticky;left:0}.vn-turn .vn-btn,.vn-pager .vn-btn{margin:0;padding:4px 12px}.vn-sort{font:inherit;color:inherit;background:none;border:0;padding:0;cursor:pointer;text-align:inherit}.vn-sort:after{content:' \2195';opacity:.45}[aria-sort=ascending] .vn-sort:after{content:' \2191';opacity:1}[aria-sort=descending] .vn-sort:after{content:' \2193';opacity:1}.vn-none{text-align:center;color:var(--muted)}.vn-cell{min-width:80px;padding:4px 8px}.vn-r .vn-cell{text-align:right}.vn-do-cell{white-space:nowrap}.vn-do-cell .vn-btn{margin:0 4px 0 0;padding:3px 10px;font-size:.9em}"
    s = s + ".vn-pager{display:flex;flex-wrap:wrap;gap:6px;margin:0 0 12px;align-items:center}.vn-pager [aria-current]{background:var(--accent);border-color:var(--accent);color:var(--accent-fg)}"
    s = s + ".vn-tree li{display:flex;gap:4px}.vn-fold{width:20px;text-align:center;color:var(--muted);flex:none}[aria-expanded=true]>.vn-fold:before{content:'\25BE'}[aria-expanded=false]>.vn-fold:before{content:'\25B8'}"
    s = s + ".vn-chat{border:1px solid var(--line);border-radius:12px;background:var(--card);margin:0 0 12px;overflow:hidden}.vn-log{height:320px;overflow-y:auto;padding:14px;display:flex;flex-direction:column;gap:8px}.vn-log>div{max-width:80%;align-self:flex-start;background:var(--bg);border:1px solid var(--line);border-radius:12px;padding:6px 12px;white-space:pre-wrap}.vn-log>.vn-me{align-self:flex-end;background:var(--sel)}.vn-log b{display:block;font-size:.8em;color:var(--muted)}.vn-say{display:flex;gap:8px;padding:10px;border-top:1px solid var(--line)}.vn-say .vn-btn{margin:0}"
    s = s + ".vn-chart{margin:0 0 16px}.vn-chart figcaption{font-weight:600;margin:0 0 8px}.vn-legend{list-style:none;display:flex;flex-wrap:wrap;gap:4px 16px;margin:0 0 10px;padding:0;font-size:.88em}.vn-legend i{display:inline-block;width:10px;height:10px;border-radius:3px;margin-right:6px}"
    s = s + ".vn-plot{display:grid;grid-template-columns:auto 1fr;gap:0 8px;font-size:.8em;color:var(--muted)}.vn-ys{position:relative;height:220px;font-variant-numeric:tabular-nums}.vn-ys span{position:absolute;right:0;transform:translateY(50%);line-height:1}.vn-ys b{visibility:hidden;font-weight:400}.vn-draw{position:relative;height:220px}.vn-draw svg{position:absolute;inset:0;width:100%;height:100%;overflow:visible}.vn-draw path{vector-effect:non-scaling-stroke;fill:none;stroke-linejoin:round}.vn-draw u{position:absolute;top:0;bottom:0}.vn-draw u:hover{border-left:1px solid var(--muted);background:linear-gradient(var(--sel),var(--sel));opacity:.35}.vn-xs{grid-column:2;display:flex;margin-top:8px}.vn-xs span{flex:1 1 0;min-width:0;text-align:center;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}"
    s = s + ".vn-pie{display:flex;flex-wrap:wrap;gap:20px;align-items:center}.vn-pie svg{width:190px;height:190px;flex:none}.vn-pie .vn-legend{flex-direction:column}"
    s = s + ".vn-tip{position:fixed;z-index:15;pointer-events:none;white-space:pre-line;background:var(--fg);color:var(--bg);font-size:.85em;padding:6px 10px;border-radius:8px;max-width:260px}"
    s = s + "@media(prefers-reduced-motion:reduce){.vn-busy>div,.vn-spin i,.vn-bones i{animation-duration:4s}}"
    vnCss$ = s
END FUNCTION

' The rules of ViewColor and ViewCss, after those of the module.
FUNCTION vnOwnCss$
    DIM s AS STRING, p AS LONG, n AS LONG
    p = 1
    DO WHILE p < LEN(vngColors)
        p = p + 4 + CVL(MID$(vngColors, p, 4)): n = CVL(MID$(vngColors, p, 4))
        s = s + MID$(vngColors, p + 4, n): p = p + 4 + n
    LOOP
    vnOwnCss$ = vnNoEnd$(s + vngCssOwn)
END FUNCTION

' CSS or JavaScript without a </ that would end its element.
FUNCTION vnNoEnd$ (text AS STRING)
    DIM s AS STRING, p AS LONG
    s = text: p = INSTR(s, "</")
    DO WHILE p
        s = LEFT$(s, p) + "\" + MID$(s, p + 1): p = INSTR(p + 2, s, "</")
    LOOP
    vnNoEnd$ = s
END FUNCTION

' The script of the page: it sends the events and puts in what changed.
FUNCTION vnScript$
    DIM s AS STRING
    s = "(function(){var D=document,H=D.documentElement,root=D.getElementById('vn-root'),box=D.getElementById('vn-toasts'),off=D.getElementById('vn-off');"
    ' typing: text boxes whose timer runs; dirty: widgets of a form not sent yet;
    ' out: the widgets of the events sent whose answer has not come, in order;
    ' st: how each table and tree is shown in this tab
    s = s + "var q=[],busy=false,typing={},dirty={},out=[],tick=null,ws=null,live=false,wait=500,st={},back='',L='en',auto=window.matchMedia?matchMedia('(prefers-color-scheme:dark)'):null;"
    ' the words of the page itself
    s = s + "var W={en:{find:'Search',prev:'Previous',next:'Next',ok:'OK',cancel:'Cancel',close:'Close',copy:'Copy',copied:'Copied',lost:'Connection lost. Trying again...',big:'The file is too large',fail:'The file could not be sent',busy:'Sending...',send:'Send',remove:'Remove',none:'Nothing found',of:'of',low:'From',high:'To',pages:'Pages'},"
    s = s + "th:{find:'ค้นหา',prev:'ก่อนหน้า',next:'ถัดไป',ok:'ตกลง',cancel:'ยกเลิก',close:'ปิด',copy:'คัดลอก',copied:'คัดลอกแล้ว',lost:'การเชื่อมต่อขาดหาย กำลังลองใหม่...',big:'ไฟล์ใหญ่เกินไป',fail:'ส่งไฟล์ไม่สำเร็จ',busy:'กำลังส่ง...',send:'ส่ง',remove:'ลบ',none:'ไม่พบข้อมูล',of:'จาก',low:'จาก',high:'ถึง',pages:'หน้า'}};"
    s = s + "function w(k){return(W[L]||W.en)[k]}"
    s = s + "function list(a){return[].slice.call(a)}"
    s = s + "function all(el,s){return list(el.querySelectorAll(s))}"
    s = s + "function make(tag,cls,text){var e=D.createElement(tag);if(cls)e.className=cls;if(text!=null)e.textContent=text;return e}"
    s = s + "function here(){return location.pathname+location.search}"
    s = s + "function toast(text,kind){fade(box.appendChild(make('div','vn-toast vn-'+kind,text)))}"
    s = s + "function fade(t){if(box.showPopover){try{box.hidePopover()}catch(x){}try{box.showPopover()}catch(x){}}"
    s = s + "setTimeout(function(){t.classList.add('vn-gone');setTimeout(function(){t.remove();if(!box.firstChild&&box.hidePopover)try{box.hidePopover()}catch(x){}},400)},3000)}"
    s = s + "function look(){var m=D.getElementById('vn-meta'),t=m&&m.dataset.theme||'light';H.dataset.theme=t=='auto'?(auto&&auto.matches?'dark':'light'):t}"
    s = s + "if(auto&&auto.addEventListener)auto.addEventListener('change',look);"
    s = s + "function meta(){var m=D.getElementById('vn-meta');if(!m)return;if(m.dataset.title)D.title=m.dataset.title;look();root.style.maxWidth=(m.dataset.width||760)+'px';"
    s = s + "var r=+m.dataset.refresh||0;if(tick){clearInterval(tick);tick=null}if(r>0)tick=setInterval(function(){if(!live&&!busy&&!q.length&&!Object.keys(typing).length)send('','tick','')},r*1000);"
    s = s + "news(root)}"
    s = s + "function news(el){all(el,'.vn-toast').forEach(function(t){box.appendChild(t);fade(t)});"
    ' what ViewDownload and ViewGo ask the page to do
    s = s + "all(el,'.vn-do').forEach(function(t){var u=t.dataset.v;t.remove();if(t.dataset.do=='go')go(u);else if(t.dataset.do=='load')location.assign(u);else{var a=make('a');a.href=u;a.download='';D.body.appendChild(a);a.click();a.remove()}})}"
    s = s + "function online(on){H.classList.toggle('vn-offline',!on);if(off)off.textContent=on?'':w('lost')}"
    ' an event goes over the WebSocket; while there is none, as a POST. ids: the
    ' widgets that keep what is in them until the answer comes
    s = s + "function send(id,k,v,ids){var m='e='+encodeURIComponent(id)+'&k='+k+'&v='+encodeURIComponent(v)+'&g='+encodeURIComponent(here());out.push(ids||(k=='set'||k=='enter'?[id]:[]));"
    s = s + "if(live&&!busy&&!q.length)ws.send(m);else{q.push(m);pump()}}"
    s = s + "function pump(){if(busy||!q.length)return;busy=true;var m=q.shift(),f=m.file;fetch(f?m.url:'/_vn/event',{method:'POST',headers:{'Content-Type':f?'application/octet-stream':'application/x-www-form-urlencoded'},body:f||m})"
    s = s + ".then(function(r){if(!r.ok)throw r;online(true);return r.text()}).then(function(h){apply(h,true)})"
    s = s + ".catch(function(r){out.shift();if(f)toast(f.name+': '+w(r&&r.status==413?'big':'fail'),'error');if(!live&&!(r&&r.status))online(false)}).then(function(){busy=false;pump()})}"
    ' the socket: 'r' or 'p', a line end, the HTML; it comes back when it drops
    s = s + "function connect(){if(!window.WebSocket)return;var c;try{c=new WebSocket((location.protocol=='https:'?'wss://':'ws://')+location.host+'/_vn/ws?d=1&g='+encodeURIComponent(here()))}catch(x){return}ws=c;c.binaryType='arraybuffer';"
    s = s + "c.onopen=function(){live=true;wait=500;online(true)};"
    s = s + "c.onmessage=function(ev){take(new Uint8Array(ev.data))};"
    s = s + "c.onclose=function(){if(ws!==c)return;var was=live;live=false;ws=null;if(was)out=[];if(!busy&&!q.length)send('','tick','');setTimeout(connect,wait);wait=Math.min(wait*2,5000)}}"
    s = s + "function held(id){return!!typing[id]||!!dirty[id]||out.some(function(a){return a.indexOf(id)>=0})}"
    ' the name an element keeps from one drawing to the next: its widget (and the
    ' part of it), or that of the first widget inside it
    s = s + "function key(e){if(e.nodeType!=1)return'';var d=e.dataset||{};"
    s = s + "if(d.id)return d.id+'@'+(d.rc||d.v||(e.type=='radio'?e.value:''))+e.tagName;if(d.key)return d.key;if(d.row)return'row'+d.row;if(d.vn)return'x'+d.vn+(d.value||'');if(e.id&&!/^vn/.test(e.id))return'#'+e.id;"
    s = s + "var c=e.firstElementChild&&e.querySelector('[data-id],[data-key]');return c?'in '+(c.dataset.id||c.dataset.key)+e.tagName:''}"
    ' makes the page like the new HTML and leaves alone what is the same, so the
    ' focus, the scroll and a video that plays stay as they are
    ' a and z: only the nodes of o from a up to z (null: to the end)
    s = s + "function kids(o,n,a,z){var old={},want={},name=new Map(),c,x,m,k,cur=a,u,i=0,fresh=list(n.childNodes),e=fresh.length;"
    ' what is the same at both ends needs no names
    s = s + "while(i<e&&cur!==z&&same(cur,fresh[i])){cur=cur.nextSibling;i++}"
    s = s + "while(e>i&&cur!==z){c=z?z.previousSibling:o.lastChild;if(!same(c,fresh[e-1]))break;z=c;e--}"
    s = s + "fresh=fresh.slice(i,e);"
    s = s + "for(c=cur;c!==z;c=c.nextSibling){k=key(c);name.set(c,k);if(k&&!old['$'+k])old['$'+k]=c}"
    s = s + "fresh.forEach(function(x){k=key(x);name.set(x,k);if(k)want['$'+k]=1});"
    s = s + "function plain(c){while(c!==z&&name.get(c))c=c.nextSibling;return c}"
    s = s + "u=plain(cur);"
    s = s + "for(i=0;i<fresh.length;i++){x=fresh[i];k=name.get(x);if(k){m=old['$'+k]||null;old['$'+k]=null}else m=u===z?null:u;"
    s = s + "if(m&&(m.nodeName!=x.nodeName||m.type!=x.type))m=null;"
    s = s + "if(m&&!k)u=plain(m.nextSibling);"
    s = s + "if(m&&k)while(cur!==z&&cur!==m&&!(name.get(cur)&&want['$'+name.get(cur)])){c=cur.nextSibling;if(cur===u)u=plain(c);o.removeChild(cur);cur=c}"
    s = s + "if(!m)o.insertBefore(x,cur);else{if(m===cur)cur=cur.nextSibling;else o.insertBefore(m,cur);sync(m,x)}}"
    s = s + "while(cur!==z){c=cur.nextSibling;o.removeChild(cur);cur=c}}"
    s = s + "function same(o,n){if(!o.isEqualNode(n))return false;if(o.nodeType==1){if(/^(INPUT|TEXTAREA|SELECT)$/.test(o.tagName))asSent(o);else all(o,'input,textarea,select').forEach(asSent)}return true}"
    ' the value the HTML of a box gives it, unless the visitor is at it
    s = s + "function asSent(e){var b=e.closest('[data-id]');if(b&&b.dataset.k!='row'&&held(b.dataset.id)||e.closest('[data-own]'))return;value(e)}"
    s = s + "function value(o){var t=o.tagName;if(t=='INPUT'){if(o.type=='checkbox'||o.type=='radio')o.checked=o.hasAttribute('checked');else if(o.type!='file')put(o,o.getAttribute('value')||'')}else if(t=='TEXTAREA')put(o,o.textContent);"
    s = s + "else if(t=='SELECT')list(o.options).forEach(function(p,i){if(p.hasAttribute('selected'))o.selectedIndex=i})}"
    s = s + "function sync(o,n){if(o.nodeType!=1){if(o.nodeValue!==n.nodeValue)o.nodeValue=n.nodeValue;return}"
    s = s + "if(o.dataset&&o.dataset.id&&o.dataset.k!='row'&&held(o.dataset.id))return;"
    s = s + "if(same(o,n))return;var keep=o.tagName=='DETAILS'||o.tagName=='DIALOG';"
    s = s + "list(o.attributes).forEach(function(a){if(!n.hasAttribute(a.name)&&!(keep&&a.name=='open'))o.removeAttribute(a.name)});"
    s = s + "list(n.attributes).forEach(function(a){if(o.getAttribute(a.name)!==a.value&&!(keep&&a.name=='open'))o.setAttribute(a.name,a.value)});"
    s = s + "if(o.hasAttribute('data-own'))return;"
    s = s + "kids(o,n,o.firstChild,null);value(o)}"
    s = s + "function put(o,v){if(o.value===v)return;var s=null,e;if(o===D.activeElement)try{s=o.selectionStart;e=o.selectionEnd}catch(x){}o.value=v;if(s!=null)try{o.setSelectionRange(s,e)}catch(x){}}"
    ' puts in new HTML with change() and keeps the focus and the scroll
    s = s + "function draw(mine,change){if(mine)out.shift();var a=D.activeElement,k,s=null,e,logs=[];"
    s = s + "if(a&&root.contains(a)){k=key(a);try{s=a.selectionStart;e=a.selectionEnd}catch(x){}}"
    s = s + "all(root,'.vn-log').forEach(function(l){if(l.scrollHeight-l.scrollTop-l.clientHeight>40)logs.push(l)});"
    s = s + "change();if(k&&D.activeElement!==a)focus(k,s,e);after(logs);meta();D.dispatchEvent(new CustomEvent('viewnest:draw'))}"
    s = s + "function parse(h){var t=D.implementation.createHTMLDocument('').createElement('main');t.innerHTML=h;return t}"
    ' all of it as text, the answer of a POST: the page is no longer made of the parts below
    s = s + "function apply(h,mine){draw(mine,function(){var t=parse(h);ready(t);whole=false;kids(root,t,root.firstChild,null)})}"
    ' over the socket come the places that differ (vnDiff$ in viewnest.bas), in bytes.
    ' data: the drawing the page has; size: the bytes of its parts; count: how many
    ' nodes each part is on the page, right while whole; touched: the nodes in which
    ' the visitor changed something, which are made like the HTML again
    s = s + "var data=new Uint8Array(0),size=[],count=[],whole=false,touched=new Set(),utf=new TextDecoder('utf-8',{ignoreBOM:true});"
    s = s + "function sum(a,i,n){for(var t=0,e=i+n;i<e;i++)t+=a[i];return t}"
    s = s + "function take(u){var at=u.indexOf(10),h=utf.decode(u.subarray(0,at)).split('|'),bits=[],len=[],places=[],o=0,i=0,j,total=0,b;at++;"
    s = s + "if(h[0][1]=='0'){data=new Uint8Array(0);size=[];whole=false}"
    s = s + "function add(a){bits.push(a);total+=a.length}"
    s = s + "h.slice(1).forEach(function(c){c=c.split(',').map(Number);var skip=c[0];j=sum(size,i,c[0]);add(data.subarray(o,o+j));for(j+=o;c[0]--;)len.push(size[i++]);o=j;"
    s = s + "var now=c.slice(4),was=sum(size,i,c[1]),mid=sum(now,0,now.length)-c[2]-c[3];b=places[places.length-1];if(b&&!skip){b[1]+=c[1];b[2]+=now.length}else places.push([len.length,c[1],now.length]);"
    s = s + "add(data.subarray(o,o+c[2]));add(u.subarray(at,at+mid));add(data.subarray(o+was-c[3],o+was));at+=mid;o+=was;i+=c[1];len=len.concat(now)});"
    s = s + "if(places.length){add(data.subarray(o));len=len.concat(size.slice(i));b=new Uint8Array(total);o=0;bits.forEach(function(x){b.set(x,o);o+=x.length});data=b;size=len}"
    s = s + "draw(h[0][0]=='r',function(){var l=L;if(!whole||root.childNodes.length!=sum(count,0,count.length)||!places.every(patch)||!mend()||L!=l)redo()});"
    s = s + "if(at<u.length)news(parse(utf.decode(u.subarray(at))))}"
    ' the HTML of n parts from i, a comment after each to see where it ends
    s = s + "function html(i,n){var h=[],o=sum(size,0,i);for(;n--;i++){h.push(utf.decode(data.subarray(o,o+size[i])),'<!--vn|-->');o+=size[i]}return h.join('')}"
    ' the nodes of each part of t, null when one of them does not end by itself (HTML
    ' of the program that is closed in a later part)
    s = s + "function ends(t,n){var c=[],k=0,e=t.firstChild,x;for(;e;e=x){x=e.nextSibling;if(e.nodeType==8&&e.data=='vn|'){c.push(k);k=0;t.removeChild(e)}else k++}return c.length==n&&!k?c:null}"
    ' the parts of one place: from part i on, was old ones become n new ones
    s = s + "function patch(c){var i=c[0],was=c[1],n=c[2],t=parse(html(i,n)),k=ends(t,n),a,z;if(!k)return false;ready(t);"
    s = s + "a=root.childNodes[sum(count,0,i)]||null;z=a;for(var j=sum(count,i,was);j--;)z=z.nextSibling;"
    s = s + "kids(root,t,a,z);count=count.slice(0,i).concat(k,count.slice(i+was));return true}"
    s = s + "function mend(){var ok=true;touched.forEach(function(e){if(!ok||e.parentNode!==root)return;var k=0,i=0,x=e;while(x=x.previousSibling)k++;while(k>=count[i])k-=count[i++];ok=patch([i,1,1])});"
    s = s + "if(!out.length&&!Object.keys(typing).length&&!Object.keys(dirty).length)touched.clear();return ok}"
    s = s + "function redo(){var t=parse(html(0,size.length)),k=ends(t,size.length);if(!k)t=parse(utf.decode(data));ready(t);kids(root,t,root.firstChild,null);count=k||[];whole=!!k&&!root.dataset.whole}"
    s = s + "function touch(e){while(e&&e.parentNode!==root)e=e.parentNode;if(e)touched.add(e)}"
    s = s + "function focus(k,s,e){all(root,'[data-id],[data-vn],[data-key],[data-row]').some(function(n){if(key(n)!=k)return false;n.focus();if(s!=null)try{n.setSelectionRange(s,e)}catch(x){}return true})}"
    ' what the page adds to the HTML before it is shown: roles, words, tables
    ' that sort, search and turn pages, trees that open
    s = s + "function ready(t){var m=t.querySelector('#vn-meta');if(m)L=m.dataset.lang||'en';H.lang=L;"
    s = s + "all(t,'[data-w]').forEach(function(e){e.setAttribute('aria-label',w(e.dataset.w));if(e.tagName=='BUTTON')e.title=w(e.dataset.w)});"
    s = s + "all(t,'[data-wt]').forEach(function(e){e.textContent=w(e.dataset.wt)});"
    s = s + "all(t,'.vn-alert').forEach(function(e){e.setAttribute('role',e.classList.contains('vn-error')?'alert':'status')});"
    s = s + "all(t,'.vn-progress').forEach(function(e){var b=e.firstElementChild;e.setAttribute('role','progressbar');e.setAttribute('aria-label',e.textContent||'%');if(!e.classList.contains('vn-busy')&&b)e.setAttribute('aria-valuenow',Math.round(parseFloat(b.style.width))||0)});"
    s = s + "all(t,'.vn-table[data-opt]').forEach(table);all(t,'[role=tree]').forEach(tree);"
    s = s + "all(t,'[data-k=row]').forEach(function(l){var r=all(l,'[data-row]'),f=null;r.forEach(function(e){if(e.getAttribute('role')=='treeitem')e.setAttribute('aria-selected','false');if(e.classList.contains('vn-sel')){e.setAttribute(e.getAttribute('role')=='treeitem'?'aria-selected':'aria-current','true');if(!e.hidden)f=e}e.tabIndex=-1});f=f||r[0];if(f)f.tabIndex=0})}"
    s = s + "function after(logs){H.classList.toggle('vn-with-side',!!root.querySelector('.vn-side'));"
    s = s + "all(root,'.vn-log').forEach(function(l){if(logs.indexOf(l)<0)l.scrollTop=l.scrollHeight});"
    s = s + "var d=all(root,'dialog.vn-modal');d.forEach(function(e){if(!e.open){if(!back&&D.activeElement)back=key(D.activeElement)||' ';e.showModal()}});if(!d.length&&back){if(D.activeElement===D.body||!D.activeElement)focus(back);back=''}}"
    s = s + "function tr(e){var i=e.querySelector('input');return(i?i.getAttribute('value')||'':e.textContent).trim()}"
    s = s + "function num(s){s=s.replace(/,/g,'');return/^[-+]?(\d+\.?\d*|\.\d+)%?$/.test(s)?parseFloat(s):null}"
    ' b: the box with the table as the program sent it. Its rows are kept (rows), with
    ' the rest of it (raw), and only those shown are copied
    s = s + "function table(b){var t=b.querySelector('table'),s=st[t.dataset.id]||(st[t.dataset.id]={c:-1,d:1,q:'',p:0}),o=t.tBodies[0];s.rows=list(o.rows);s.sorted=s.low=null;o.textContent='';s.raw=b.cloneNode(true);fill(b,s)}"
    s = s + "function fill(b,s){var t=b.querySelector('table'),id=t.dataset.id,o=' '+b.dataset.opt+' ',body=t.tBodies[0],rows=s.rows,size=+b.dataset.size||0,f,g,n,p;"
    s = s + "if(o.indexOf(' sort ')>=0){list(t.tHead.rows[0].cells).forEach(function(h,i){if(h.dataset.no)return;var c=make('button','vn-sort',h.textContent);c.type='button';c.dataset.sort=i;c.dataset.key='sort'+i;h.textContent='';h.appendChild(c);h.setAttribute('aria-sort',s.c==i?(s.d>0?'ascending':'descending'):'none')});"
    s = s + "if(s.c>=0){p=s.c+' '+s.d;if(!s.sorted||s.by!=p){f=new Intl.Collator(L,{numeric:true,sensitivity:'base'});g=rows.map(function(r,i){var t=r.cells[s.c]?tr(r.cells[s.c]):'';return{i:i,t:t,n:num(t)}});"
    s = s + "g.sort(function(a,b){if(!a.t||!b.t)return(a.t?0:1)-(b.t?0:1);return s.d*(a.n!=null&&b.n!=null?a.n-b.n:f.compare(a.t,b.t))});s.sorted=g.map(function(a){return a.i});s.by=p}}}"
    s = s + "p=s.c>=0&&s.sorted||rows.map(function(r,i){return i});"
    s = s + "if(o.indexOf(' search ')>=0){f=make('input');f.type='search';f.placeholder=w('find');f.setAttribute('aria-label',w('find'));f.setAttribute('value',s.q);f.dataset.find=id;f.dataset.key='find'+id;g=make('div','vn-find');g.appendChild(f);b.insertBefore(g,b.firstChild);"
    s = s + "g=s.q.trim().toLowerCase();if(g){if(!s.low)s.low=rows.map(function(r){return list(r.cells).map(function(c){return c.dataset.no?'':tr(c).toLowerCase()}).join('\n')});p=p.filter(function(i){return s.low[i].indexOf(g)>=0})}}"
    s = s + "rows=p.map(function(i){return s.rows[i]});"
    s = s + "n=rows.length;if(size){s.p=Math.max(0,Math.min(s.p,Math.ceil(n/size)-1));p=s.p*size;rows=rows.slice(p,p+size);"
    s = s + "if(n>size){f=make('div','vn-turn');[['prev',-1,s.p>0],0,['next',1,p+size<n]].forEach(function(a){if(!a){f.appendChild(make('span','',(p+1)+'-'+Math.min(n,p+size)+' '+w('of')+' '+n));return}var c=make('button','vn-btn',w(a[0]));c.type='button';c.disabled=!a[2];c.dataset.turn=a[1];c.dataset.key=a[0]+id;f.appendChild(c)});b.appendChild(f)}}"
    s = s + "rows.forEach(function(r){body.appendChild(r.cloneNode(true))});"
    s = s + "if(!n){f=body.insertRow().insertCell();f.colSpan=99;f.className='vn-none';f.textContent=w('none')}}"
    s = s + "function again(b){var s=st[b.querySelector('table').dataset.id],n=s.raw.cloneNode(true);fill(n,s);all(n,'[data-row]').forEach(function(e,i){e.tabIndex=i?-1:0;if(e.classList.contains('vn-sel'))e.setAttribute('aria-current','true')});sync(b,n)}"
    s = s + "function tree(l){var s=st[l.dataset.id]||(st[l.dataset.id]={}),e=all(l,'li'),shut=99;e.forEach(function(x,i){var v=+x.getAttribute('aria-level'),n=e[i+1],has=n&&+n.getAttribute('aria-level')>v,k=x.dataset.row+x.textContent,o=s[k]==null?!l.dataset.shut:s[k];"
    s = s + "if(v<=shut)shut=99;x.hidden=v>shut;if(has){x.setAttribute('aria-expanded',o);if(!o&&shut==99)shut=v}})}"
    s = s + "function fold(x,o){var l=x.closest('[role=tree]');if(!x.hasAttribute('aria-expanded'))return false;if(o==null)o=x.getAttribute('aria-expanded')!='true';st[l.dataset.id][x.dataset.row+x.textContent]=o;tree(l);touch(l);return true}"
    s = s + "function val(t){return t.type=='checkbox'?(t.checked?'1':'0'):t.value}"
    ' the value of a widget made of several parts
    s = s + "function many(b){var t=b.dataset.t;if(t=='tags')return all(b,'[data-tag]').map(function(c){return c.dataset.tag}).join('|');"
    s = s + "if(t=='range')return all(b,'input').map(function(i){return i.value}).join(',');return all(b,'input').filter(function(i){return i.checked}).map(function(i){return i.value}).join(',')}"
    s = s + "function changed(b){var id=b.dataset.id;touch(b);if(b.closest('form'))dirty[id]=1;else{delete dirty[id];send(id,'set',many(b))}}"
    s = s + "function tag(b){var i=b.querySelector('input'),v=i.value.replace(/[|\x00-\x1f]/g,' ').trim(),u=b.querySelector('ul');i.value='';touch(b);if(!v||all(b,'[data-tag]').some(function(c){return c.dataset.tag==v}))return;"
    s = s + "var c=make('li','',v),x=make('button','','\u00d7');c.dataset.tag=v;x.type='button';x.dataset.rm='1';x.setAttribute('aria-label',w('remove')+' '+v);c.appendChild(x);u.appendChild(c);changed(b)}"
    s = s + "function submit(b){var f=b.closest('form'),v=[],ids=[];if(f){all(f,'[data-t=tags]').forEach(tag);if(!f.reportValidity())return;"
    s = s + "all(f,'[data-k=set],[data-k=many]').forEach(function(e){if(e.disabled||(e.type=='radio'&&!e.checked))return;var id=e.dataset.id;ids.push(id);delete dirty[id];v.push(encodeURIComponent(id)+'='+encodeURIComponent(e.dataset.k=='many'?many(e):val(e)))})}"
    s = s + "flush();send(b.dataset.id,'form',v.join('&'),ids)}"
    s = s + "function texty(t){return!t.dataset.late&&(t.tagName=='TEXTAREA'||(t.tagName=='INPUT'&&['checkbox','radio','range','color','date','time','datetime-local','month','week','file'].indexOf(t.type)<0))}"
    s = s + "function flush(){for(var id in typing){clearTimeout(typing[id].t);var el=typing[id].el;delete typing[id];send(id,'set',el.value)}}"
    s = s + "function go(u){flush();if(here()!=u)history.pushState(null,'',u);dirty={};send('','go','');scrollTo(0,0)}"
    s = s + "window.addEventListener('popstate',function(){dirty={};send('','go','')});"
    ' a question with two buttons, before a click is sent
    s = s + "function ask(b,yes){var d=make('dialog','vn-modal vn-ask'),r=make('div','vn-row'),n=make('button','vn-btn',w('cancel')),y=make('button',b.className,b.textContent),p=make('p','',b.dataset.ask);p.id='vn-ask';d.setAttribute('role','alertdialog');d.setAttribute('aria-labelledby','vn-ask');"
    s = s + "r.appendChild(n);r.appendChild(y);d.appendChild(p);d.appendChild(r);D.body.appendChild(d);n.onclick=function(){d.close()};y.onclick=function(){d.close();yes()};d.addEventListener('close',function(){d.remove()});d.showModal()}"
    s = s + "function copy(s){function done(){toast(w('copied'),'ok')}function old(){var t=make('textarea');t.value=s;var p=D.querySelector('dialog[open]')||D.body;p.appendChild(t);t.select();var k=D.execCommand('copy');t.remove();if(k)done()}"
    s = s + "if(navigator.clipboard&&window.isSecureContext)navigator.clipboard.writeText(s).then(done,old);else old()}"
    s = s + "function say(b){var i=b.closest('.vn-chat').querySelector('input'),v=i.value;if(!v.trim())return;delete dirty[i.dataset.id];send(i.dataset.id,'say',v,[i.dataset.id]);touch(i);i.value='';i.focus()}"
    s = s + "root.addEventListener('submit',function(ev){ev.preventDefault()});"
    s = s + "root.addEventListener('click',function(ev){var e=ev.target,t,b,s;"
    s = s + "if(t=e.closest('a[data-go]')){if(ev.ctrlKey||ev.metaKey||ev.shiftKey||ev.button)return;ev.preventDefault();go(t.getAttribute('href'));return}"
    s = s + "if(t=e.closest('[data-copy]')){copy(t.dataset.copy||t.parentNode.querySelector('code').textContent);return}"
    s = s + "if(t=e.closest('[data-sort],[data-turn]')){b=t.closest('.vn-table');s=st[b.querySelector('table').dataset.id];if(t.dataset.turn)s.p+=+t.dataset.turn;else{s.d=s.c==+t.dataset.sort?-s.d:1;s.c=+t.dataset.sort;s.p=0}again(b);return}"
    s = s + "if(t=e.closest('[data-rm]')){b=t.closest('[data-t]');t.parentNode.remove();changed(b);b.querySelector('input').focus();return}"
    s = s + "if(e.closest('.vn-fold')){fold(e.closest('li'));return}"
    s = s + "if((t=e.closest('[data-vn]'))&&!/^(INPUT|SELECT|TEXTAREA)$/.test(t.tagName)){ev.preventDefault();flush();send('x:'+t.dataset.vn,'set',t.dataset.value||'');return}"
    s = s + "t=e.closest('[data-k]');if(!t||!root.contains(t)||t.disabled)return;s=t.dataset.k;"
    s = s + "if(s=='click'){ev.preventDefault();b=function(){flush();send(t.dataset.id,'click','')};if(t.dataset.ask)ask(t,b);else b()}else if(s=='pick'){flush();send(t.dataset.id,'set',t.dataset.v)}"
    s = s + "else if(s=='act'){flush();send(t.dataset.id,'act',t.dataset.v)}else if(s=='submit'){ev.preventDefault();submit(t)}else if(s=='said')say(t);"
    s = s + "else if(s=='row'){var r=e.closest('[data-row]');if(r){flush();send(t.dataset.id,'set',r.dataset.row)}}});"
    s = s + "root.addEventListener('input',function(ev){var t=ev.target,d=t.dataset,b,s;if(!d)return;"
    s = s + "if(d.find){b=t.closest('.vn-table');s=st[d.find];s.q=t.value;s.p=0;again(b);return}touch(t);"
    s = s + "if(d.k=='say'){if(t.value)dirty[d.id]=1;else delete dirty[d.id];return}"
    s = s + "if(b=t.closest('[data-k=many]')){dirty[b.dataset.id]=1;if(b.dataset.t=='range'){s=b.querySelectorAll('input');if(+s[0].value>+s[1].value){if(t==s[0])s[0].value=s[1].value;else s[1].value=s[0].value}b.querySelector('output').textContent=s[0].value+' - '+s[1].value}return}"
    s = s + "if(d.k!='set')return;if(t.type=='range'){var o=t.parentNode.querySelector('output');if(o)o.textContent=t.value}"
    s = s + "if(t.closest('form')){dirty[d.id]=1;return}if(!texty(t))return;"
    s = s + "var id=d.id;if(typing[id])clearTimeout(typing[id].t);typing[id]={el:t,t:setTimeout(function(){delete typing[id];send(id,'set',t.value)},350)}});"
    s = s + "root.addEventListener('change',function(ev){var t=ev.target,d=t.dataset,b,id;if(!d||d.find)return;id=d.id;touch(t);"
    s = s + "if(d.vn){send('x:'+d.vn,'set',val(t));return}"
    s = s + "if(d.k=='file'){list(t.files).forEach(function(f){out.push([]);q.push({file:f,url:'/_vn/upload?e='+encodeURIComponent(id)+'&n='+encodeURIComponent(f.name)+'&t='+encodeURIComponent(f.type)+'&g='+encodeURIComponent(here())})});if(q.length)toast(w('busy'),'info');t.value='';pump();return}"
    s = s + "if(d.k=='cell'){send(id,'cell',d.rc+','+t.value,[id]);return}"
    s = s + "if(b=t.closest('[data-k=many]')){if(b.dataset.t=='tags'){if(!b.closest('form'))delete dirty[b.dataset.id];tag(b)}else changed(b);return}"
    s = s + "if(d.k!='set')return;if(t.closest('form')){dirty[id]=1;return}"
    s = s + "if(texty(t)){if(typing[id]){clearTimeout(typing[id].t);delete typing[id];send(id,'set',t.value)}return}send(id,'set',val(t))});"
    s = s + "root.addEventListener('keydown',function(ev){var t=ev.target,k=ev.key,d=t.dataset,b,e,i;if(!d||ev.isComposing)return;"
    ' the arrows move in lists, tables, trees and tabs; Enter and space choose
    s = s + "if(d.row&&t.closest('[data-k=row]')){e=all(t.closest('[data-k=row]'),'[data-row]').filter(function(x){return!x.hidden});i=e.indexOf(t);"
    s = s + "if(k=='Enter'||k==' '){ev.preventDefault();flush();send(t.closest('[data-k=row]').dataset.id,'set',d.row);return}"
    s = s + "if(k=='ArrowRight'||k=='ArrowLeft'){if(t.getAttribute('role')!='treeitem')return;ev.preventDefault();b=t.getAttribute('aria-expanded');if(b==(k=='ArrowRight'?'false':'true')){fold(t);return}"
    s = s + "if(k=='ArrowRight'){if(b)e[i+1].focus()}else while(e[--i])if(+e[i].getAttribute('aria-level')<+t.getAttribute('aria-level')){e[i].focus();break}return}"
    s = s + "i=k=='ArrowDown'?i+1:k=='ArrowUp'?i-1:k=='Home'?0:k=='End'?e.length-1:-1;if(e[i]){ev.preventDefault();e[i].focus()}return}"
    s = s + "if(t.getAttribute('role')=='tab'){e=all(t.parentNode,'[role=tab]');i=e.indexOf(t)+(k=='ArrowRight'?1:k=='ArrowLeft'?-1:99);if(i<50){ev.preventDefault();i=e[(i+e.length)%e.length];i.focus();i.click()}return}"
    s = s + "if(t.tagName!='INPUT')return;"
    s = s + "if(b=t.closest('[data-t=tags]')){if((k=='Enter'||k==',')&&t.value.trim()){ev.preventDefault();if(!b.closest('form'))delete dirty[b.dataset.id];tag(b)}else if(k=='Enter')ev.preventDefault();else if(k=='Backspace'&&!t.value){e=all(b,'[data-tag]').pop();if(e){e.remove();changed(b)}}return}"
    s = s + "if(k!='Enter')return;if(d.k=='say'){ev.preventDefault();say(t);return}if(d.k=='cell'){ev.preventDefault();t.blur();return}"
    s = s + "if(b=t.closest('form')){ev.preventDefault();if(e=b.querySelector('[data-k=submit]:not(:disabled)'))submit(e);return}"
    s = s + "if(d.k=='set'&&(texty(t)||d.late)){var id=d.id;if(typing[id]){clearTimeout(typing[id].t);delete typing[id]}ev.preventDefault();send(id,'enter',t.value)}});"
    ' Escape in a ViewModal
    s = s + "root.addEventListener('cancel',function(ev){var d=ev.target;if(d.tagName!='DIALOG')return;ev.preventDefault();flush();send(d.dataset.id,'click','')},true);"
    ' ViewKey: a letter is the key it is on, also with a Thai keyboard
    s = s + "D.addEventListener('keydown',function(ev){var k=ev.key.toLowerCase(),c=/^(Key|Digit)(.)$/.exec(ev.code||''),t=ev.target,m=(ev.ctrlKey||ev.metaKey?'ctrl+':'')+(ev.altKey?'alt+':'');if(k==' ')k='space';if(ev.repeat||ev.isComposing)return;"
    s = s + "if(!m&&k.length==1&&/^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName))return;var n=[m+(ev.shiftKey?'shift+':'')+k,m+(k.length==1?k:'')];if(c)n.push(m+(ev.shiftKey?'shift+':'')+c[2].toLowerCase());"
    s = s + "all(root,'[data-keys]').some(function(e){if(n.indexOf(e.dataset.keys)<0)return false;ev.preventDefault();flush();send(e.dataset.id,'click','');return true})});"
    ' the values of a chart under the mouse
    s = s + "var tip=D.body.appendChild(make('div','vn-tip'));tip.hidden=true;"
    s = s + "root.addEventListener('mouseover',function(ev){var t=ev.target.closest&&ev.target.closest('[data-tip]');tip.hidden=!t;if(t){tip.textContent=t.dataset.tip.trim();var r=t.getBoundingClientRect(),x=r.left+r.width/2-tip.offsetWidth/2;tip.style.left=Math.max(8,Math.min(x,innerWidth-tip.offsetWidth-8))+'px';tip.style.top=Math.max(8,r.top-tip.offsetHeight-8)+'px'}});"
    s = s + "root.addEventListener('mouseleave',function(){tip.hidden=true});"
    ' for ViewScript
    s = s + "window.viewnest={send:function(n,v){flush();send('x:'+n,'set',v==null?'':String(v))},go:go};"
    s = s + "ready(root);H.dataset.on=1;after([]);meta();connect()})();"
    vnScript$ = s
END FUNCTION
