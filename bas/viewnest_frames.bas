'===============================================================================
' viewnest_frames ('$IMPORT:'viewnest_frames', which brings viewnest and dataframe)
'===============================================================================
' Tables and charts of dataframe on a page of viewnest.
'
'   '$IMPORT:'viewnest_frames'
'   ViewApp "Sales"
'   sales = DF_ReadCSV("sales.csv")
'   DO WHILE ViewOpen
'       row = ViewFrame(sales, row, "sort|search|pages:20")
'       ViewChartFrame "line", "Sales", sales, "month", "sales, costs"
'   LOOP
'
' Names that start with vn are the module's own and may change.
'===============================================================================

'$IMPORT:'viewnest'
'$IMPORT:'dataframe'

' A frame as a ViewTable, its columns (or only those of cols: "name, price")
' as headers, numbers on the right. Gives back the chosen row, 1 the first, 0
' none; that is row - 1 for DF_Get. options as in ViewTable: what is typed in a
' cell goes to the frame, and in a column of numbers only a number does.
FUNCTION ViewFrame& (frame AS LONG, chosen AS LONG, OPTIONAL options AS STRING = "", OPTIONAL cols AS STRING = "")
    DIM shown AS LONG, rows AS LONG, n AS LONG, r AS LONG, c AS LONG, heads AS STRING, h AS STRING
    ViewFrame& = chosen
    shown = frame
    IF cols <> "" THEN shown = DF_Select(frame, cols)
    rows = DF_Rows(shown): n = DF_Cols(shown)
    IF rows < 0 OR n < 1 THEN EXIT FUNCTION ' no frame (DF_Strict 0)
    REDIM colName(1 TO n) AS STRING, cells(1 TO rows + 1, 1 TO n) AS STRING
    FOR c = 1 TO n
        colName(c) = DF_Name(shown, c - 1)
        h = colName(c)
        DO WHILE INSTR(h, "|")
            MID$(h, INSTR(h, "|"), 1) = "/"
        LOOP
        IF DF_Type(shown, colName(c)) = "number" THEN h = h + ">"
        IF c > 1 THEN heads = heads + "|"
        heads = heads + h
        IF vngPhase = 2 THEN ' the turn that draws
            FOR r = 1 TO rows
                cells(r, c) = DF_GetText(shown, r - 1, colName(c))
            NEXT
        END IF
    NEXT
    ViewFrame& = ViewTable(heads, cells(), rows, chosen, options)
    IF vngTblAct = "edit" AND vngTblCol > 0 THEN
        h = cells(vngTblRow, vngTblCol)
        IF DF_Type(frame, colName(vngTblCol)) = "text" THEN
            DF_SetText frame, vngTblRow - 1, colName(vngTblCol), h
        ELSEIF vnIsNumber(h) THEN
            DF_Set frame, vngTblRow - 1, colName(vngTblCol), VAL(h)
        ELSE ' not a number: nothing was changed
            vngTblAct = "": vngTblRow = 0: vngTblCol = 0: vngChanged = 0
        END IF
    END IF
    IF shown <> frame THEN DF_Free shown
END FUNCTION

' A ViewChart of columns of a frame: labels from the column x, a line or set of
' bars for each of the number columns ys ("sales, costs"; up to 8). A missing
' number counts as 0.
SUB ViewChartFrame (kind AS STRING, title AS STRING, frame AS LONG, x AS STRING, ys AS STRING)
    DIM part AS LONG, rows AS LONG, r AS LONG, c AS LONG, t AS STRING, labels AS STRING
    IF vngPhase = 2 THEN
        part = DF_Select(frame, ys)
        rows = DF_Rows(part)
        IF rows > 0 THEN
            FOR r = 0 TO rows - 1
                t = DF_GetText(frame, r, x)
                DO WHILE INSTR(t, "|")
                    MID$(t, INSTR(t, "|"), 1) = "/"
                LOOP
                IF r > 0 THEN labels = labels + "|"
                labels = labels + t
            NEXT
            REDIM v(1 TO rows) AS DOUBLE
            FOR c = 0 TO DF_Cols(part) - 1
                t = DF_Name(part, c)
                IF DF_Type(part, t) = "number" THEN
                    FOR r = 1 TO rows
                        v(r) = 0: IF DF_IsNA(part, r - 1, t) = 0 THEN v(r) = DF_Get(part, r - 1, t)
                    NEXT
                    ViewChartData DF_Name(part, c), v()
                END IF
            NEXT
        END IF
        IF part THEN DF_Free part
    END IF
    ViewChart kind, title, labels
END SUB

' A chart of dataframe (DF_Chart), for the kinds ViewChart does not have, such as
' "scatter" and "hist". alt says what is on it; pixels is its width (0 its own).
SUB ViewPlot (chart AS LONG, OPTIONAL alt AS STRING = "", OPTIONAL pixels AS LONG = 0)
    IF vngPhase = 2 THEN ViewImage ViewDataUrl(DF_ChartSVG(chart), "image/svg+xml"), alt, pixels
END SUB
