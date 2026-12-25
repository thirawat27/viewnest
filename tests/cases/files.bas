' Files both ways: ViewUpload, ViewDownload, and files of the program that
' the page shows (ViewImage), whole and in parts.
'$IMPORT:'viewnest'
$CONSOLE:ONLY
'$INCLUDE:'client.bi'
DIM SHARED link AS STRING, media AS STRING
OPEN "ten.svg" FOR OUTPUT AS #1: PRINT #1, "0123456789";: CLOSE #1
OPEN "none.webm" FOR OUTPUT AS #1: CLOSE #1
ViewApp "Files", 18421, 0
bin$ = CHR$(0) + CHR$(255) + "a" + CHR$(13) + CHR$(10)
DO
    IF ViewPoll THEN
        IF ViewUpload("Photo", "image/*", -1) THEN
            PRINT "[file "; ViewFileName; " | "; ViewFileType; LEN(ViewFileData); ViewFileData = bin$; "]"
        ELSEIF LEN(ViewFileData) THEN
            PRINT "[left over]"
        END IF
        IF ViewButton("Export") THEN ViewDownload "../รายงาน 1.csv", bin$
        ViewImage "ten.svg", "Ten <b>", 100
        ViewImage "not there.png", "Missing"
        ViewImage "https://example.com/a.png?x=1&y=2"
        ViewImage ViewDataUrl(bin$, "image/png")
        ViewVideo "none.webm"
    END IF
    IF NOT tcBusy THEN
        IF stepNo > 0 THEN Report what$
        stepNo = stepNo + 1
        SELECT CASE stepNo
            CASE 1: what$ = "the page": AskGet "/"
            CASE 2: Upload "ภาพ 1.png", bin$, ""
            CASE 3: Upload "..\..\C:\a<b>|c?.txt. ", bin$, ""
            CASE 4: Upload "...", bin$, ""
            CASE 5: Upload "con.txt", bin$, ""
            CASE 6: Upload STRING$(180, "a") + "ก.jpeg", "", ""
            CASE 7: Upload STRING$(179, "a") + "กกกกกกกกก.jpeg", "", ""
            CASE 8: Upload "x", bin$, "Origin: http://evil.example" + CHR$(13) + CHR$(10)
            CASE 9: what$ = "export": AskEvent "b:Export", "click", ""
            CASE 10: what$ = "the download": AskGet link
            CASE 11: what$ = "a guess": AskGet "/_vn/file/abc"
            CASE 12: Part ""
            CASE 13: Part "bytes=2-4"
            CASE 14: Part "bytes=7-"
            CASE 15: Part "bytes=-3"
            CASE 16: Part "bytes=-99"
            CASE 17: Part "bytes=5-99"
            CASE 18: Part "bytes=10-"
            CASE 19: Part "bytes=4-2"
            CASE 20: Part "bytes=x-9"
            CASE 21: Part "bytes=1-2,4-5"
            CASE 22: Part "bytes=99999999999999999999-"
            CASE 23: what$ = "another file": AskGet "/_vn/media/ten.svg"
            CASE 24: KILL "ten.svg": Part ""
            CASE ELSE: EXIT DO
        END SELECT
    ELSE
        dummy = Arrived
    END IF
LOOP
ViewClose
KILL "none.webm"
SYSTEM

SUB Upload (fileName AS STRING, bytes AS STRING, more AS STRING)
    SHARED what$
    what$ = "upload " + LEFT$(fileName, 40)
    AskWith "POST", "/_vn/upload?e=" + UrlEncode("j:Photo") + "&n=" + UrlEncode(fileName) + "&t=image%2Fpng&g=%2F", more, bytes
END SUB

SUB Part (range AS STRING)
    SHARED what$
    what$ = "media " + range
    IF range = "" THEN AskGet media ELSE AskWith "GET", media, "Range: " + range + CHR$(13) + CHR$(10), ""
END SUB

' The answer without the letters that are new in every run.
SUB Report (what AS STRING)
    DIM b AS STRING, p AS LONG
    b = AnswerBody$
    PRINT "== "; what; ": "; AnswerStatus$
    IF what = "the page" OR what = "export" THEN
        DO
            p = INSTR(p + 1, b, "/_vn/")
            IF p = 0 THEN EXIT DO
            IF MID$(b, p + 5, 5) = "file/" THEN link = MID$(b, p, 32): MID$(b, p + 10, 22) = STRING$(22, "*")
            IF MID$(b, p + 5, 6) = "media/" THEN
                IF media = "" THEN media = MID$(b, p, 33)
                MID$(b, p + 11, 22) = STRING$(22, "*")
            END IF
        LOOP
        IF what = "export" THEN b = MID$(b, INSTR(b, "<i class='vn-do'"))
        PRINT b
    ELSEIF INSTR(what, "upload") = 0 THEN
        Head "Content-Type": Head "Content-Range": Head "Accept-Ranges": Head "Content-Disposition"
        Head "X-Content-Type-Options": Head "Content-Security-Policy"
        PRINT "  "; LEN(b); "bytes";
        IF INSTR(what, "media") THEN PRINT " "; b ELSE PRINT
    END IF
END SUB

SUB Head (header AS STRING)
    IF AnswerHeader$(header) <> "" THEN PRINT "   "; header; ": "; AnswerHeader$(header)
END SUB
'$INCLUDE:'client.bm'
