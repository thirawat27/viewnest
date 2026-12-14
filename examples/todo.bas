' A to-do list in the browser: cards, a row of widgets, a list, a check box,
' a select, a progress bar and buttons that change the data.
'   qb run examples/todo.bas
'$IMPORT:'viewnest'
$CONSOLE:ONLY
DIM SHARED task(1 TO 50) AS STRING, done(1 TO 50) AS LONG, prio(1 TO 50) AS LONG, count AS LONG
DIM shown(1 TO 50) AS STRING
AddTask "Buy coffee beans", 2
AddTask "Write the README", 1
AddTask "Call the bank", 3
level = 2

ViewApp "To do"
DO WHILE ViewOpen
    ViewHeading "To do", 1

    ViewCard "New task"
    ViewRow
    newTask$ = ViewInput("Task", newTask$)
    entered = ViewEntered
    level = ViewSelect("Priority", "High|Normal|Low", level)
    IF ViewButton("Add", "primary") OR entered THEN
        IF LTRIM$(newTask$) = "" THEN
            ViewToast "Type a task first", "warn"
        ELSEIF count = 50 THEN
            ViewToast "The list is full", "error"
        ELSE
            AddTask newTask$, level: ViewToast "Added: " + newTask$, "ok": newTask$ = ""
        END IF
    END IF
    ViewEnd
    ViewEnd

    ViewCard "Tasks"
    hideDone = ViewCheck("Hide the tasks that are done", hideDone)
    IF ViewChanged THEN pick = 0
    n = 0
    FOR i = 1 TO count
        IF NOT (hideDone AND done(i)) THEN
            n = n + 1: shown(n) = MID$("!! !  ", prio(i) * 2 - 1, 2) + " " + task(i)
            IF done(i) THEN shown(n) = shown(n) + "  (done)"
        END IF
    NEXT
    pick = ViewList(shown(), n, pick)
    IF pick > n THEN pick = 0
    IF pick THEN
        k = TaskOfShown(pick, hideDone)
        ViewRow
        IF ViewButton("Done / not done") THEN done(k) = NOT done(k)
        IF ViewButton("Delete", "danger") THEN DeleteTask k: pick = 0: ViewToast "Deleted"
        ViewEnd
    ELSE
        ViewNote "Click a task to change it."
    END IF
    finished = 0
    FOR i = 1 TO count: IF done(i) THEN finished = finished + 1
    NEXT
    IF count THEN ViewProgress finished / count, _TOSTR$(finished) + " of " + _TOSTR$(count) + " done"
    ViewEnd
LOOP
SYSTEM

SUB AddTask (t AS STRING, p AS LONG)
    count = count + 1: task(count) = t: prio(count) = p: done(count) = 0
END SUB

SUB DeleteTask (k AS LONG)
    DIM i AS LONG
    FOR i = k TO count - 1
        task(i) = task(i + 1): done(i) = done(i + 1): prio(i) = prio(i + 1)
    NEXT
    count = count - 1
END SUB

FUNCTION TaskOfShown& (pick AS LONG, hideDone AS LONG)
    DIM i AS LONG, n AS LONG
    FOR i = 1 TO count
        IF NOT (hideDone AND done(i)) THEN n = n + 1
        IF n = pick THEN TaskOfShown& = i: EXIT FUNCTION
    NEXT
END FUNCTION
