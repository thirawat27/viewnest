' viewnest_extra with dataframe and codemark, checked with qbtest: a frame as a
' table that is edited, its columns as a chart, a chart of dataframe, a QR code, barcodes.
'$IMPORT:'viewnest_extra'
'$IMPORT:'qbtest'
$CONSOLE:ONLY
'$INCLUDE:'client.bi'
DIM SHARED menu AS LONG, row AS LONG, scatter AS LONG, did AS STRING, shown AS STRING
menu = DF_ParseCSV("Name,Price,a|b" + CHR$(10) + "Tea <b>,40,x" + CHR$(10) + "กาแฟ,55.5," + CHR$(10) + "Cake,,z")
scatter = DF_Chart("scatter", "Prices")
DF_ChartFrame scatter, menu, "Price", "Price"
ViewApp "Frames", 18427, 0

TestTiming 0
TestGroup "the page"
AskGet "/": Wait1: shown = AnswerBody$
Test "a frame is a table": ExpectContains shown, "<th>Name</th><th class='vn-r'>Price</th><th>a/b</th>"
ExpectContains shown, "value='Tea &lt;b&gt;'": ExpectContains shown, "value='55.5'"
Test "only some columns": ExpectContains shown, "<th class='vn-r'>Price</th><th>Name</th></tr>"
Test "columns as a chart": ExpectContains shown, "<th>กาแฟ</th><td>55.5</td>"
Test "a missing number is 0": ExpectContains shown, "<th>Cake</th><td>0</td>"
Test "a chart of dataframe": ExpectContains shown, "alt='Prices' width='300'"
ExpectContains shown, Picture$(DF_ChartSVG(scatter))
Test "a QR code": ExpectContains shown, Picture$(QrSvg("สวัสดี", 8, 4, "M")) + "' alt='Hello' width='200'"
Test "too much for a QR code": ExpectContains shown, "vn-error'>" + HtmlText(LongQr$)
Test "a barcode": ExpectContains shown, Picture$(BarSvg(Ean13Bars("885000000001"))) + "' alt='8850000000010'>"
ExpectContains shown, Picture$(BarSvg(Code128Bars("A-12"))) + "' alt='A-12' width='150'"
Test "no barcode": ExpectContains shown, "vn-error'>" + HtmlText(BadBars$)

TestGroup "events"
Test "a text": Cell "2,1,Latte 'ใหญ่'": ExpectText DF_GetText(menu, 1, "Name"), "Latte 'ใหญ่'": ExpectText did, "edit 2 1"
Test "a number": Cell "1,2,42.5": ExpectEqual DF_Get(menu, 0, "Price"), 42.5: ExpectText did, "edit 1 2"
Test "a missing number": Cell "3,2,7": ExpectEqual DF_Get(menu, 2, "Price"), 7
Test "not a number": Cell "1,2,many": ExpectEqual DF_Get(menu, 0, "Price"), 42.5: ExpectText did, ""
Test "nothing for a number": Cell "1,2,": ExpectEqual DF_Get(menu, 0, "Price"), 42.5
Test "a column that is not edited": Cell "1,3,no": ExpectText DF_GetText(menu, 0, "a|b"), "x"
Test "a row that is not there": Cell "4,1,no": ExpectEqual DF_Rows(menu), 3
Test "a chosen row": AskEvent "g:Name|Price>|a/b", "set", "2": Wait1: ExpectEqual row, 2
Test "a column of some": AskEvent "g:Price>|Name", "cell", "3,2,Pie": Wait1: ExpectText DF_GetText(menu, 2, "Name"), "Pie"
TestDone -1
ViewClose
SYSTEM

SUB Cell (what AS STRING)
    did = ""
    AskEvent "g:Name|Price>|a/b", "cell", what
    Wait1
END SUB

SUB Wait1
    DO
        IF ViewPoll THEN
            row = ViewFrame(menu, row, "sort|edit:1,2")
            IF ViewTableAction <> "" THEN did = ViewTableAction + STR$(ViewTableRow) + STR$(ViewTableColumn)
            dummy = ViewFrame(menu, 0, "edit:2", "Price, Name")
            ViewChartFrame "bar", "Prices", menu, "Name", "Price"
            ViewPlot scatter, "Prices", 300
            ViewQr "สวัสดี", "Hello"
            ViewQr STRING$(5000, "x")
            ViewBarcode Ean13Bars("885000000001"), "8850000000010"
            ViewBarcode Code128Bars("A-12"), "A-12", 150
            ViewBarcode Ean13Bars("12")
        END IF
    LOOP UNTIL Arrived
END SUB

FUNCTION Picture$ (svg AS STRING)
    Picture$ = HtmlText("data:image/svg+xml;base64," + Base64_Encode(svg))
END FUNCTION

' What codemark says of a text that is too long.
FUNCTION LongQr$
    DIM s AS STRING
    s = QrSvg(STRING$(5000, "x"))
    LongQr$ = CodeError
END FUNCTION

' What codemark says of digits that are no code.
FUNCTION BadBars$
    DIM s AS STRING
    s = Ean13Bars("12")
    BadBars$ = CodeError
END FUNCTION
'$INCLUDE:'client.bm'
