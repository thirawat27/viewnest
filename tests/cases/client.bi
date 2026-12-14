' A small HTTP client for the tests: one request at a time. Send starts it,
' Arrived reads it, Answer$ / AnswerBody$ give what came back.
DIM SHARED tcConn AS LONG, tcGot AS STRING, tcBusy AS LONG, tcPrev AS STRING
