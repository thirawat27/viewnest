' A job that runs in the program between turns, its progress pushed to every
' open page with ViewUpdate: the page asks for nothing and needs no refresh.
'   qb run examples/worker.bas
'$IMPORT:'viewnest'
$CONSOLE:ONLY

ViewApp "Worker"
DO
    IF ViewPoll THEN
        ViewHeading "A job in the background", 1
        IF running THEN
            ViewProgress done / 100, _TOSTR$(done) + " of 100"
            IF ViewButton("Cancel", "danger") THEN running = 0: ViewToast "Cancelled at" + STR$(done), "warn"
        ELSE
            IF ViewButton("Start", "primary") THEN running = -1: done = 0
            IF done = 100 THEN ViewAlert "Done: 100 steps.", "ok"
        END IF
        ViewNote "Pages open:" + STR$(ViewPages) + ". Open another one: it shows the same job."
    ELSEIF running THEN
        _DELAY 0.05 ' one step of the job
        done = done + 1
        IF done = 100 THEN running = 0
        ViewUpdate ' every page draws the new progress
    ELSE
        _DELAY 0.01
    END IF
LOOP
