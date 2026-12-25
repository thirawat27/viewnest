' Charts: the numbers on the axis, where the points are, and numbers that are
' hard to draw (none, all the same, more than a chart can show, negative, very large and very small).
'$IMPORT:'viewnest'
$CONSOLE:ONLY
'$INCLUDE:'client.bi'
DIM a(1 TO 4) AS DOUBLE, b(0 TO 2) AS DOUBLE, nine(1 TO 10) AS DOUBLE, one(1 TO 1) AS DOUBLE, big(1 TO 2) AS DOUBLE, many(1 TO 500) AS DOUBLE
a(1) = 10: a(2) = -5: a(3) = 0: a(4) = 35
b(0) = 1.5: b(1) = 2.25: b(2) = .1
FOR i = 1 TO 10: nine(i) = i: NEXT
FOR i = 1 TO 500: many(i) = i: NEXT
one(1) = 1234567.891
big(1) = 1D+200: big(2) = 1D-12
ViewApp "Charts", 18424, 0
DO
    IF ViewPoll THEN
        ViewChartData "A <1>", a(): ViewChartData "B", b(), 2
        ViewChart "bar", "Bars", "Q1|Q2|<Q3>|ไตร 4"
        ViewChartData "", b()
        ViewChart "line", "Line", "a|b"
        ViewChartData "", a()
        ViewChart "area", "Area", ""
        ViewChart "line", "No data", ""
        ViewChartData "", one()
        ViewChart "line", "One", "x"
        ViewChartData "", nine()
        ViewChart "pie", "Ten parts", "a|b|c|d|e|f|g|h|i|j"
        ViewChartData "", one()
        ViewChart "pie", "One part", "x"
        ViewChartData "", a(), 0
        ViewChart "pie", "None", "x"
        ViewChartData "", big()
        ViewChart "bar", "Large and small", "x|y"
        ViewChartData "", many()
        ViewChart "line", "Many", ""
    END IF
    IF tcBusy = 0 THEN
        IF stepNo THEN EXIT DO
        stepNo = 1: AskGet "/"
    ELSE
        dummy = Arrived
    END IF
LOOP
' (the long one only in short)
s$ = AnswerBody$
p = INSTR(s$, "<figcaption>Many")
PRINT MID$(LEFT$(s$, p - 1), INSTR(s$, CHR$(10)) + 1)
PRINT MID$(s$, p, INSTR(p, s$, "<svg") - p)
PRINT "strips and rows left out:"; INSTR(p, s$, "<u ") = 0; INSTR(p, s$, "<table") = 0
ViewClose
SYSTEM
'$INCLUDE:'client.bm'
