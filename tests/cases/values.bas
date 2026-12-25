' The widgets that give back a value: what the page is, what comes back for
' an event, and events that no page would send.
'$IMPORT:'viewnest'
$CONSOLE:ONLY
'$INCLUDE:'client.bi'
DIM tree(1 TO 4) AS STRING, who(1 TO 2) AS STRING, said(1 TO 2) AS STRING
tree(1) = "Drinks": tree(2) = "  Tea": tree(3) = "        Far too deep": tree(4) = "Cakes"
who(1) = "Ann": said(1) = "Hi <b>": who(2) = "Bo": said(2) = "สวัสดี"
guests# = 2: picks$ = "3,1,9": tags$ = "red|blue": price$ = "80,20": part = 1: page = 7
long$ = "&H11111111111111111"
ViewApp "Values", 18418, 0
DO
    IF ViewPoll THEN
        guests# = ViewNumber("Guests", guests#, 1, 12, .5): c = ViewChanged: e = ViewEntered
        free# = ViewNumber("Any", free#): c = c OR ViewChanged
        loud = ViewSwitch("Sound", loud): c = c OR ViewChanged
        picks$ = ViewMulti("On", "Coffee|Tea|Cocoa", picks$): c = c OR ViewChanged
        tags$ = ViewTags("Tags", tags$): c = c OR ViewChanged
        stars = ViewRating("Stars", stars, 3): c = c OR ViewChanged
        price$ = ViewRange("Price", price$, 0, 100, 5): c = c OR ViewChanged
        part = ViewTabs("One|Two", part): c = c OR ViewChanged
        page = ViewPager(page, 20): c = c OR ViewChanged
        leaf = ViewTree(tree(), 4, leaf, 0): c = c OR ViewChanged
        new$ = ViewChat("Message", who(), said(), 2, "Bo"): IF new$ <> "" THEN PRINT "[said "; new$; "]"
        IF ViewKey("Shift+Ctrl+S") THEN PRINT "[keys]"
        IF ViewConfirm("Clear", "Really 'all'?", "danger") THEN PRINT "[clear]"
        IF ViewEvent("like") THEN PRINT "[like "; ViewEventValue; "]"
        ViewDisable
        IF ViewButton("Off") THEN PRINT "[a button that is off]"
        ViewDisable
        off$ = ViewInput("Fixed", "as it is")
        IF c THEN PRINT "["; guests#; free#; loud; " "; picks$; " "; tags$; stars; price$; part; page; leaf; "]"
        IF e THEN PRINT "[enter]"
    END IF
    IF NOT tcBusy THEN
        IF stepNo = 1 THEN ShowAnswer what$
        IF stepNo > 1 THEN PRINT what$ + ": " + AnswerStatus$
        stepNo = stepNo + 1
        SELECT CASE stepNo
            CASE 1: what$ = "the page": AskGet "/"
            CASE 2: Try "n:Guests", "set", "7.5"
            CASE 3: Try "n:Guests", "enter", "99"
            CASE 4: Try "n:Guests", "set", "many"
            CASE 5: Try "n:Any", "set", "-1e-7"
            CASE 6: Try "n:Any", "set", long$
            CASE 7: Try "w:Sound", "set", "1"
            CASE 28: Try "q:Message", "say", "not UTF-8: " + CHR$(224) + CHR$(184) + " " + CHR$(255): what$ = "bytes that are not UTF-8"
            CASE 8: Try "m:On", "set", "2,3,3,7,x"
            CASE 9: Try "m:On", "set", ""
            CASE 10: Try "z:Tags", "set", " a |b||a|c" + CHR$(10) + "d"
            CASE 11: Try "y:Stars", "set", "3"
            CASE 12: Try "y:Stars", "set", "4"
            CASE 13: Try "h:Price", "set", "90,30"
            CASE 14: Try "h:Price", "set", "-5,1000"
            CASE 15: Try "h:Price", "set", "5"
            CASE 16: Try "a:One|Two", "set", "2"
            CASE 17: Try "a:One|Two", "set", "0"
            CASE 18: Try "p:pager", "set", "20"
            CASE 19: Try "p:pager", "set", "21"
            CASE 20: Try "e:tree", "set", "3"
            CASE 21: Try "q:Message", "say", "Hello ไทย"
            CASE 22: Try "q:Message", "say", "  "
            CASE 23: Try "k:shift+ctrl+s", "click", ""
            CASE 24: Try "b:Clear", "click", ""
            CASE 25: Try "x:like", "set", "3"
            CASE 26: Try "b:Off", "click", ""
            CASE 27: Try "i:Fixed", "set", "changed"
            CASE ELSE: EXIT DO
        END SELECT
    ELSE
        dummy = Arrived
    END IF
LOOP
PRINT "off: "; off$
PRINT ViewPicked("1,13", 3); ViewPicked("1,13", 13); ViewLow("20,80"); ViewHigh("20,80"); ViewLow("x"); ViewHigh("")
ViewClose
SYSTEM

SUB Try (id AS STRING, kind AS STRING, value AS STRING)
    SHARED what$
    what$ = id + " " + kind + " " + value
    AskEvent id, kind, value
END SUB
'$INCLUDE:'client.bm'
