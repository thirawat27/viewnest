' A small shop: a side bar and pages with addresses, charts, a table that
' sorts, searches and is edited, a form in a window, and a chat with a name
' for every visitor. The numbers are kept in frames of dataframe, and an order is
' paid with a PromptPay QR code (codemark, with the text of siamtext).
'   qbit install viewnest siamtext
'   qb run examples/dashboard.bas
'$IMPORT:'viewnest_extra'
'$IMPORT:'siamtext_numbers'
$CONSOLE:ONLY
DIM SHARED orders AS LONG, lastNo AS LONG
DIM who(1 TO 200) AS STRING, said(1 TO 200) AS STRING
lf$ = CHR$(10)
months = DF_ParseCSV("Month,Sales,Costs" + lf$ + "Jan,42000,30500" + lf$ + "Feb,38500,29000" + lf$ + "Mar,51200,33100" + lf$ + "Apr,47800,35600" + lf$ + "May,60100,37900" + lf$ + "Jun,66400,41200")
sold = DF_ParseCSV("Item,Share" + lf$ + "Coffee,48" + lf$ + "Tea,27" + lf$ + "Cakes,15" + lf$ + "Beans,10")
sample = DF_ParseCSV("No.,Customer,Item,Price" + lf$ + "0,x,x,0") ' says which columns are numbers
orders = DF_Head(sample, 0)
DF_Free sample
FOR i = 1 TO 23
    AddOrder MID$("Ann   Bo    ChaidaDao   ", (i MOD 4) * 6 + 1, 6), MID$("Coffee  Thai tea", (i MOD 2) * 8 + 1, 8), 40 + i * 35 MOD 400
NEXT

ViewApp "Shop"
ViewAddPage "/", "Overview"
ViewAddPage "/orders", "Orders"
ViewAddPage "/orders/:id"
ViewAddPage "/chat", "Chat"
ViewTheme "auto"
ViewColor "accent", "#0f766e", "#2dd4bf"
ViewWidth 960
DO WHILE ViewOpen
    ViewSidebar
    ViewHeading "Shop", 3
    ViewNav
    ViewEnd

    IF ViewPage("/") THEN
        ViewHeading "Overview", 1
        ViewGrid 3
        ViewMetric "Sales in June", "66,400", "+10.5% from May"
        ViewMetric "Orders", _TOSTR$(DF_Rows(orders))
        ViewMetric "Returns", "12", "-3 from May"
        ViewEnd
        ViewGrid 2, 320
        ViewCard ""
        ViewChartFrame "line", "Sales and costs", months, "Month", "Sales, Costs"
        ViewEnd
        ViewCard ""
        ViewChartFrame "pie", "What is sold", sold, "Item", "Share"
        ViewEnd
        ViewEnd

    ELSEIF ViewPage("/orders") THEN
        ViewHeading "Orders", 1
        ViewRow
        IF ViewButton("New order", "primary") THEN adding = -1
        IF ViewButton("Export") THEN ViewDownload "orders.csv", DF_ToCSV(orders)
        ViewEnd
        row = ViewFrame(orders, 0, "sort|search|pages:8|edit:4|buttons:Delete")
        IF row THEN ViewGo "/orders/" + DF_GetText(orders, row - 1, "No.")
        IF ViewTableAction = "edit" THEN ViewToast "The price of order " + DF_GetText(orders, ViewTableRow - 1, "No.") + " is " + DF_GetText(orders, ViewTableRow - 1, "Price"), "ok"
        IF ViewTableAction = "Delete" THEN DeleteOrder ViewTableRow

        adding = ViewModal("New order", adding)
        IF adding THEN
            ViewForm
            ViewRequired
            customer$ = ViewInput("Customer", customer$)
            item = ViewSelect("Item", "Coffee|Thai tea", item)
            price# = ViewNumber("Price", price#, 0, 10000)
            IF ViewSubmit("Add") AND customer$ <> "" THEN
                AddOrder customer$, MID$("Coffee  Thai tea", (item = 2) * -8 + 1, 8), price#
                ViewToast "Added", "ok"
                adding = 0: customer$ = "": price# = 0
            END IF
            ViewEnd
            ViewEnd
        END IF

    ELSEIF ViewPage("/orders/:id") THEN
        ViewCrumbs "Overview|Orders|No. " + ViewParam("id"), "/|/orders"
        found = -1
        FOR i = 0 TO DF_Rows(orders) - 1
            IF DF_GetText(orders, i, "No.") = ViewParam("id") THEN found = i
        NEXT
        IF found >= 0 THEN
            due# = DF_Get(orders, found, "Price")
            ViewHeading DF_GetText(orders, found, "Customer"), 1
            ViewSteps "Paid|Packed|Sent", 1
            ViewText DF_GetText(orders, found, "Item") + " for " + ThaiMoney(due#) + " baht (" + BahtTextEnglish(due#) + ")"
            ViewQr PromptPayPayload("0812345678", due#), "PromptPay QR code"
        ELSE
            ViewAlert "There is no such order.", "warn"
        END IF

    ELSEIF ViewPage("/chat") THEN
        ViewHeading "Chat", 1
        ' ViewGet and ViewSet: every visitor has a name of their own
        me$ = ViewInput("Your name", ViewGet("name", "Guest"))
        ViewSet "name", me$
        new$ = ViewChat("Message", who(), said(), messages, me$)
        IF new$ <> "" AND messages < 200 THEN messages = messages + 1: who(messages) = me$: said(messages) = new$
    END IF
LOOP
SYSTEM

SUB AddOrder (customer AS STRING, item AS STRING, price AS DOUBLE)
    DIM more AS LONG, n AS LONG
    n = DF_Rows(orders)
    IF n >= 1000 THEN EXIT SUB
    lastNo = lastNo + 1
    more = DF_AddRow(orders)
    DF_Free orders
    orders = more
    DF_Set orders, n, "No.", lastNo
    DF_SetText orders, n, "Customer", RTRIM$(customer)
    DF_SetText orders, n, "Item", RTRIM$(item)
    DF_Set orders, n, "Price", price
END SUB

SUB DeleteOrder (row AS LONG)
    DIM less AS LONG
    less = DF_DropRow(orders, row - 1)
    DF_Free orders
    orders = less
END SUB
