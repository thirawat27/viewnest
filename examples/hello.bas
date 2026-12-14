' The smallest view: a text box, a button and a message.
'   qb run examples/hello.bas       (the browser opens by itself)
'$IMPORT:'viewnest'
$CONSOLE:ONLY

ViewApp "Hello"
DO WHILE ViewOpen
    ViewHeading "Hello from QBNex", 1
    who$ = ViewInput("Your name", who$)
    entered = ViewEntered ' Enter in the box greets too
    IF ViewButton("Greet", "primary") OR entered THEN ViewToast "Hello, " + who$ + "!", "ok"
    IF who$ <> "" THEN ViewText "You typed " + STR$(LEN(who$)) + " bytes."
LOOP
SYSTEM
