'===============================================================================
' viewnest_codes ('$IMPORT:'viewnest_codes', which brings viewnest and codemark)
'===============================================================================
' QR codes and barcodes of codemark on a page of viewnest.
'
'   '$IMPORT:'viewnest_codes'
'   ViewApp "Codes"
'   DO WHILE ViewOpen
'       ViewQr ViewUrl
'       ViewBarcode Ean13Bars("885000000001"), "8850000000010"
'   LOOP
'
' Names that start with vn are the module's own and may change.
'===============================================================================

'$IMPORT:'viewnest'
'$IMPORT:'codemark'

' A QR code of text, pixels wide. alt says what it is for. level as in QrMake.
' Text that does not fit in a QR code shows a message (CodeError).
SUB ViewQr (text AS STRING, OPTIONAL alt AS STRING = "QR", OPTIONAL pixels AS LONG = 200, OPTIONAL level AS STRING = "M")
    DIM svg AS STRING
    IF vngPhase <> 2 THEN EXIT SUB
    svg = QrSvg(text, 8, 4, level)
    IF svg = "" THEN ViewAlert CodeError, "error": EXIT SUB
    ViewImage ViewDataUrl(svg, "image/svg+xml"), alt, pixels
END SUB

' A barcode; bars is what Ean13Bars, Code128Bars and the others of codemark
' give. alt says what it is, such as its number; pixels is its width (0 its own,
' which is the sharpest). For "", no code, it shows the message (CodeError).
SUB ViewBarcode (bars AS STRING, OPTIONAL alt AS STRING = "Barcode", OPTIONAL pixels AS LONG = 0)
    IF vngPhase <> 2 THEN EXIT SUB
    IF bars = "" THEN ViewAlert CodeError, "error": EXIT SUB
    ViewImage ViewDataUrl(BarSvg(bars), "image/svg+xml"), alt, pixels
END SUB
