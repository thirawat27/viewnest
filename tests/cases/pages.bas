' Pages with addresses: which are there, what is drawn at each, their
' parameters and queries, links, and links that must not be made.
'$IMPORT:'viewnest'
$CONSOLE:ONLY
'$INCLUDE:'client.bi'
ViewApp "Pages", 18419, 0
ViewAddPage "/", "Home"
ViewAddPage "/orders", "Orders"
ViewAddPage "/orders/:id/:part"
ViewAddPage "/ร้าน", "ร้าน"
DO
    IF ViewPoll THEN
        IF ViewTurn THEN
            ViewText "at " + ViewPath
            ViewNav
            IF ViewPage("/orders") THEN
                ViewText "page " + ViewQuery("page", "none") + " of " + ViewQuery("q")
                IF ViewButton("First") THEN ViewGo "/orders/1/items"
                IF ViewButton("Away") THEN ViewGo "/logout"
                IF ViewButton("Script") THEN ViewGo "java" + CHR$(9) + "script:alert(1)"
            ELSEIF ViewPage("/orders/:id/:part") THEN
                ViewCrumbs "Home|Orders|No. " + ViewParam("id"), "/|/orders"
                ViewText ViewParam("part") + ViewParam("nothing")
                ViewLink "In the view", "/orders"
                ViewLink "Outside", "https://example.com/"
                ViewLink "Bad", " JavaScript:alert(1)"
                ViewLink "Worse", "data:text/html,<script>"
            ELSEIF ViewPage("/ร้าน") THEN
                ViewText "ร้าน"
            END IF
        ELSE
            PRINT "[other request " + RequestPath + "]"
            IF Route("GET", "/api") THEN Reply "api " + ViewPath + "."
        END IF
    END IF
    IF NOT tcBusy THEN
        IF stepNo > 0 THEN ShowAnswer what$
        stepNo = stepNo + 1
        SELECT CASE stepNo
            CASE 1: Look "/"
            CASE 2: Look "/orders?page=2&q=a%26b+c"
            CASE 3: Look "/orders/"
            CASE 4: Look "/orders/7/%3Cb%3E"
            CASE 5: Look "/%E0%B8%A3%E0%B9%89%E0%B8%B2%E0%B8%99"
            CASE 6: Look "/orders/7"
            CASE 7: Look "/orders/7/a/b"
            CASE 8: Look "/orders//a"
            CASE 9: Look "/api"
            CASE 10: Click "/orders", "b:First"
            CASE 11: Click "/orders", "b:Away"
            CASE 12: Click "/orders", "b:Script"
            CASE 13: Click "/nowhere", "b:First"
            CASE 14: what$ = "go": AskFrom "/orders?page=5", "", "", "go", ""
            CASE 15: what$ = "HEAD": AskWith "HEAD", "/orders", "", ""
            CASE 16: what$ = "POST to a page": AskWith "POST", "/orders", "", ""
            CASE ELSE: EXIT DO
        END SELECT
    ELSE
        dummy = Arrived
    END IF
LOOP
ViewClose
SYSTEM

SUB Look (address AS STRING)
    SHARED what$
    what$ = address
    AskGet address
END SUB

SUB Click (address AS STRING, id AS STRING)
    SHARED what$
    what$ = "click " + id + " at " + address
    AskFrom address, "", id, "click", ""
END SUB
'$INCLUDE:'client.bm'
