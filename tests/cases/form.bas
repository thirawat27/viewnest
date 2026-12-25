' A form: all its values in one turn, errors and hints below the widgets,
' and a form inside a window that opens and closes.
'$IMPORT:'viewnest'
$CONSOLE:ONLY
'$INCLUDE:'client.bi'
opened = -1: sort1 = 1
ViewApp "Form", 18422, 0
DO
    IF ViewPoll THEN
        opened = ViewModal("Edit <it>", opened)
        IF opened THEN
            ViewForm
            IF tried AND INSTR(mail$, "@") = 0 THEN ViewError "Not an e-mail address"
            ViewHint "We do not share it": ViewPlaceholder "you@example.com": ViewRequired
            ViewSuggest "ann@example.com|bo@example.com"
            mail$ = ViewInput("E-mail", mail$, "email"): c$ = STR$(ViewChanged)
            ok = ViewCheck("Agree", ok): c$ = c$ + STR$(ViewChanged)
            sort1 = ViewSelect("Sort", "New|Old", sort1): c$ = c$ + STR$(ViewChanged)
            tags$ = ViewTags("Tags", tags$): c$ = c$ + STR$(ViewChanged)
            ViewDisable
            fixed$ = ViewInput("Fixed", "same")
            note$ = ViewTextArea("Note", note$): c$ = c$ + STR$(ViewChanged)
            IF ViewSubmit("Save") THEN
                tried = -1
                PRINT "[mail="; mail$; " ok="; ok; " sort="; sort1; " tags="; tags$; " fixed="; fixed$; " note="; note$; "]"; c$
                IF INSTR(mail$, "@") THEN opened = 0
            END IF
            ViewEnd
            ViewEnd
        ELSE
            IF ViewButton("Open") THEN opened = -1
        END IF
    END IF
    IF NOT tcBusy THEN
        IF stepNo > 0 THEN ShowAnswer what$
        stepNo = stepNo + 1
        SELECT CASE stepNo
            CASE 1: what$ = "the page": AskGet "/"
            CASE 2: what$ = "a wrong address": Fill "Bo & co", "1", "2", "a|b", CHR$(10) + "x=1"
            CASE 3: what$ = "a right one": Fill "bo@example.com", "0", "9", "", ""
            CASE 4: what$ = "sent again, closed": Fill "no@example.com", "1", "1", "z", "z"
            CASE 5: what$ = "open": AskEvent "b:Open", "click", ""
            CASE 6: what$ = "no fields": AskEvent "u:Save", "form", "&&=&x"
            CASE 7: what$ = "open": AskEvent "b:Open", "click", ""
            CASE 8: what$ = "Escape": AskEvent "o:Edit <it>", "click", ""
            CASE ELSE: EXIT DO
        END SELECT
    ELSE
        dummy = Arrived
    END IF
LOOP
ViewClose
SYSTEM

SUB Fill (mail AS STRING, ok AS STRING, sort1 AS STRING, tags AS STRING, note AS STRING)
    DIM v AS STRING
    v = Pair$("i:E-mail", mail) + "&" + Pair$("c:Agree", ok) + "&" + Pair$("s:Sort", sort1) + "&" + Pair$("z:Tags", tags)
    AskEvent "u:Save", "form", v + "&" + Pair$("i:Fixed", "changed") + "&" + Pair$("t:Note", note)
END SUB

FUNCTION Pair$ (id AS STRING, value AS STRING)
    Pair$ = UrlEncode(id) + "=" + UrlEncode(value)
END FUNCTION
'$INCLUDE:'client.bm'
