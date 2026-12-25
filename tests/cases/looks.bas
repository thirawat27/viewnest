' What only shows something: badges, numbers, steps, people, code, Markdown,
' boxes; and the look of the page: colours, language, CSS and a script.
'$IMPORT:'viewnest'
$CONSOLE:ONLY
'$INCLUDE:'client.bi'
ViewApp "Looks", 18425, 0
ViewTheme "auto"
ViewColor "accent", "#fff", "#123456"
ViewColor "Background", "teal"
ViewColor "accent", "red;} body{display:none"
ViewColor "nothing", "red"
ViewCss "p{color:red}</style><b>"
ViewScript "document.title='</script>'"
ViewLanguage "th"
DO
    IF ViewPoll THEN
        ViewSidebar: ViewText "side": ViewEnd
        ViewGrid 2, 300
        ViewMetric "Sales", "1,200", "+5%": ViewMetric "Costs", "<900>", "-5%": ViewMetric "Same", "0", "as before"
        ViewEnd
        ViewDetails "More '1'", -1, "g": ViewText "inside": ViewEnd
        ViewDetails "Closed": ViewEnd
        ViewBadge "<new>": ViewBadge "ok", "OK": ViewBadge "odd", "x' onclick='"
        ViewSteps "One|Two|Three", 2
        ViewAvatar "ann lee smith": ViewAvatar "เอก ไชยา": ViewAvatar "": ViewAvatar "Élan"
        ViewCode "a < b" + CHR$(10) + "  c", "ba'sic"
        ViewMarkdown "# T" + CHR$(10) + "<script>x</script> [l](javascript:x)"
        ViewCopy "Copy", "'quoted' ไทย"
        ViewSpinner "Wait": ViewSpinner: ViewSkeleton 2
        v# = ViewSlider("Tiny", .0000001, 0, 1, .0000001)
        v# = ViewSlider("Tenths", 8.3, 0, 10, .1)
        n$ = ViewTextArea("Text", CHR$(10) + "after an empty line")
    END IF
    IF tcBusy = 0 THEN
        IF stepNo THEN EXIT DO
        stepNo = 1: AskGet "/"
    ELSE
        dummy = Arrived
    END IF
LOOP
ShowAnswer "the page"
PRINT "lang: "; MID$(tcGot, INSTR(tcGot, "<html"), 36)
PRINT "script: "; MID$(tcGot, INSTR(tcGot, "<script>document.title"), 60)
ViewClose
SYSTEM
'$INCLUDE:'client.bm'
