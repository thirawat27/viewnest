# viewnest

ทำแอปที่หน้าจอเป็นหน้าเว็บแต่ตรรกะเขียนด้วย BASIC ของ [QBNex](https://github.com/thirawat27/QBNex)
มีปุ่ม ช่องกรอก ตัวเลือก รายการ ตาราง แถบความคืบหน้า และข้อความแจ้งเตือน ที่อัปเดตในเบราว์เซอร์ทันที
เขียนด้วยภาษา QBNex ล้วน ทำงานบน [webnest](https://github.com/thirawat27/webnest) ไม่มีไลบรารีภายนอก
ใช้ได้เหมือนกันบน Windows, Linux และ macOS

[English](README.md)

```basic
'$IMPORT:'viewnest'
$CONSOLE:ONLY

ViewApp "สวัสดี"
DO WHILE ViewOpen
    ViewHeading "สวัสดีจาก QBNex", 1
    who$ = ViewInput("ชื่อของคุณ", who$)
    IF ViewButton("ทักทาย", "primary") THEN ViewToast "สวัสดีคุณ " + who$, "ok"
LOOP
SYSTEM
```

ครบทั้งแอปแล้ว `ViewApp` เปิดเว็บเซิร์ฟเวอร์และเปิดเบราว์เซอร์ให้เอง ลูปบอกว่าในหน้ามีอะไรบ้าง
แบบเดียวกับลูปของ [formkit](https://github.com/thirawat27/formkit) ที่บอกว่าในหน้าต่างมีอะไร และวิดเจ็ตคืนค่าของมันกลับมา
จะเปลี่ยนหรือไม่ก็ตาม ไม่ต้องเขียน HTML, JavaScript หรือตัวจัดการอีเวนต์เลย และหน้าเว็บก็ดูดีโดยไม่ต้องเขียน CSS เอง
(มีธีมมืดให้ด้วย)

## ติดตั้ง

```sh
qbit install viewnest          # จากทะเบียนกลาง ติดตั้ง webnest ให้ด้วย
qbit install ./viewnest        # หรือจากสำเนาของ repo นี้
```

## Showcase

<table align="center">
  <tr>
    <td width="50%" align="center"><a href="docs/images/gallery.png"><img src="docs/images/gallery.png" width="100%" alt="Every widget on one page"></a><br><b><a href="examples/gallery.bas">gallery</a></b><br>วิดเจ็ตทุกตัวในหน้าเดียว</td>
    <td width="50%" align="center"><a href="docs/images/dark.png"><img src="docs/images/dark.png" width="100%" alt="The same page in the dark theme"></a><br><b><a href="examples/gallery.bas">gallery: dark</a></b><br>ติ๊กช่องเดียวก็เปลี่ยนธีม</td>
  </tr>
  <tr>
    <td width="50%" align="center"><a href="docs/images/todo.png"><img src="docs/images/todo.png" width="100%" alt="A to-do list"></a><br><b><a href="examples/todo.bas">todo</a></b><br>ช่องกรอก รายการ ความคืบหน้า และข้อความแจ้ง</td>
    <td width="50%" align="center"><a href="docs/images/phone.png"><img src="docs/images/phone.png" width="100%" alt="The gallery on a phone"></a><br><b><a href="examples/gallery.bas">gallery: phone</a></b><br>คอลัมน์เรียงลงมาเองบนโทรศัพท์</td>
  </tr>
</table>

## ตัวอย่าง

| | |
|---|---|
| [hello](examples/hello.bas) | ช่องกรอก ปุ่ม และข้อความแจ้ง |
| [todo](examples/todo.bas) | รายการสิ่งที่ต้องทำ: การ์ด แถว รายการ ช่องติ๊ก ตัวเลือก และแถบความคืบหน้า |
| [gallery](examples/gallery.bas) | วิดเจ็ตทุกแบบ สวิตช์ธีมมืด ตาราง และนาฬิกาที่อัปเดตเอง |
| [worker](examples/worker.bas) | งานที่ทำระหว่างรอบของลูป ส่งความคืบหน้าไปทุกหน้าด้วย `ViewUpdate` |
| [dashboard](examples/dashboard.bas) | แถบข้าง หลายหน้าที่มีที่อยู่ของตัวเอง กราฟ ตารางที่เรียง ค้นหา และแก้ได้ แบบฟอร์มในหน้าต่าง และแชตที่ผู้ใช้แต่ละคนมีชื่อของตัวเอง ใช้ร่วมกับ [dataframe](https://github.com/thirawat27/dataframe), [codemark](https://github.com/thirawat27/codemark) และ [siamtext](https://github.com/thirawat27/siamtext) (`qbit install siamtext`) |
| [controls](examples/controls.bas) | วิดเจ็ตที่เหลือ: ตัวเลข แท็ก ดาว ช่วงค่า แท็บ ต้นไม้ ไฟล์ โค้ด และ Markdown |

```sh
qb run examples/todo.bas
```

## ทำงานอย่างไร

1. เบราว์เซอร์ขอหน้า `/` ลูปทำงานหนึ่งรอบ แล้ววิดเจ็ตสร้างหน้าเว็บขึ้นมา จากนั้นหน้าเว็บเปิด WebSocket มาที่โปรแกรม (`/_vn/ws`)
2. การคลิก การแก้ค่า หรือการกด Enter ในหน้าเว็บจะถูกส่งมาที่โปรแกรมทาง WebSocket
3. ลูปทำงานหนึ่งรอบพร้อมอีเวนต์นั้น (`ViewButton` ได้ -1, `ViewInput` ได้ข้อความใหม่ ฯลฯ) แล้วทำอีกรอบเพื่อวาดหน้าตามสถานะใหม่
   หน้านั้นและทุกหน้าที่เปิดอยู่จะได้รับเฉพาะไบต์ของ HTML ที่ต่างจากที่แสดงอยู่
4. โปรแกรมวาดหน้าเองได้โดยไม่ต้องรอให้หน้าเว็บขอ: `ViewRefresh` ทุกกี่วินาที และ `ViewUpdate` เมื่อโปรแกรมเปลี่ยนค่าเอง

เบราว์เซอร์จะเก็บโฟกัสและตำแหน่งเคอร์เซอร์ไว้ที่เดิม ข้อความที่กำลังพิมพ์จะส่งไปเมื่อหยุดพิมพ์ การพิมพ์จึงรู้สึกเป็นปกติ
อีเวนต์ส่งไปทีละอันตามลำดับ ถ้าการเชื่อมต่อหลุด (รีสตาร์ตโปรแกรม หรือเครื่องหลับ) หน้าเว็บจะจางลงและเชื่อมต่อใหม่เอง
ถ้าใช้ WebSocket ไม่ได้ (เบราว์เซอร์เก่า หรือ proxy ที่ไม่ส่งต่อ WebSocket) หน้าเว็บจะส่งอีเวนต์เป็น `POST /_vn/event`
และขอรอบของ `ViewRefresh` เอง แบบเดียวกับ viewnest 0.1

## วิดเจ็ต

| | |
|---|---|
| `IF ViewButton("บันทึก", [style$]) THEN` | `style$` เป็น `"primary"`, `"danger"` หรือ `""` |
| `s$ = ViewInput("ชื่อ", s$, [kind$])` | `kind$` เป็น `text`, `password`, `number`, `email`, `date`, `time`, `datetime-local`, `month`, `week`, `search`, `tel`, `url`, `color` |
| `v# = ViewNumber("จำนวนคน", v#, 1, 12)` | ได้เฉพาะตัวเลขที่อยู่ในช่วง |
| `s$ = ViewTextArea("บันทึก", s$, [rows])` | หลายบรรทัด |
| `ok = ViewCheck("ยอมรับ", ok)`, `ViewSwitch` | -1 หรือ 0 |
| `n = ViewSelect("จังหวัด", "กรุงเทพ\|ภูเก็ต", n)` | รายการแบบกดเปิด 1 คือตัวแรก 0 คือยังไม่เลือก |
| `n = ViewRadio("ขนาด", "S\|M\|L", n)` | แสดงทุกตัวเลือก |
| `s$ = ViewMulti("เปิด", "กาแฟ\|ชา\|โกโก้", s$)` | เลือกได้หลายข้อ ได้ `"1,3"` |
| `s$ = ViewTags("แท็ก", s$)` | คำหลายคำ ได้ `"แดง\|ฟ้า"` |
| `n = ViewRating("คะแนน", n)`, `s$ = ViewRange("ราคา", s$, 0, 500)` | ดาว 1 ถึง 5 ดวง และช่วงค่าที่มีสองปุ่มเลื่อน ได้ `"20,80"` |
| `v# = ViewSlider("เสียง", v#, 0, 100, [step])` | แถบเลื่อน |
| `row = ViewTable("สินค้า\|ราคา>", cells$(), rows, row)` | `cells$(แถว, คอลัมน์)` คลิกเพื่อเลือกแถว `>` ชิดขวา |
| `row = ViewTable(..., row, "sort\|search\|pages:20\|edit:2\|buttons:ลบ")` | ตารางที่เรียง ค้นหา แบ่งหน้า และแก้ได้ `ViewTableAction` กับ `ViewTableRow` บอกว่าผู้ใช้ทำอะไรที่แถวไหน |
| `i = ViewList(items$(), count, i)` | คลิกเพื่อเลือก 1 คือตัวแรก |
| `n = ViewTree(items$(), count, n)`, `n = ViewTabs("หนึ่ง\|สอง", n)`, `n = ViewPager(n, pages)` | ต้นไม้ (เว้นวรรคสองช่องต่อหนึ่งระดับ) แท็บ และปุ่มเปลี่ยนหน้า |
| `IF ViewUpload("รูป", "image/*") THEN` | ได้รับไฟล์แล้ว อ่านจาก `ViewFileName` และ `ViewFileData` |
| `IF ViewConfirm("ล้าง", "แน่ใจไหม") THEN`, `IF ViewKey("Ctrl+S") THEN` | ปุ่มที่ถามก่อน และปุ่มลัดบนแป้นพิมพ์ |
| `new$ = ViewChat("ข้อความ", who$(), said$(), count, me$)` | แชต คืนข้อความที่เพิ่งส่งมา |
| `ViewProgress fraction, [text$]` | 0 ถึง 1 ค่าติดลบคือกำลังทำงานแบบไม่รู้เวลาจบ |

`ViewChanged` เป็น -1 เมื่อวิดเจ็ตที่เพิ่งวาดถูกเปลี่ยนในรอบนี้ ส่วน `ViewEntered` เป็น -1 เมื่อกด Enter ใน `ViewInput` ที่เพิ่งวาด
ถ้ามีวิดเจ็ตสองตัวที่ชื่อเหมือนกันต้องตั้งชื่อให้ เช่น `ViewId "delete" + STR$(i)`

คำสั่งที่เขียนไว้ก่อนวิดเจ็ตจะมีผลกับวิดเจ็ตตัวถัดไป: `ViewHint`, `ViewError`, `ViewPlaceholder`, `ViewSuggest`,
`ViewRequired` และ `ViewDisable` ส่วนในแบบฟอร์ม ค่าทุกช่องจะมาพร้อมกันเมื่อกดปุ่มส่ง

```basic
ViewForm
IF tried AND INSTR(mail$, "@") = 0 THEN ViewError "อีเมลไม่ถูกต้อง"
mail$ = ViewInput("อีเมล", mail$, "email")
IF ViewSubmit("บันทึก") THEN tried = -1
ViewEnd
```

## ข้อความและการแจ้งเตือน

`ViewHeading text$, [level]`, `ViewText`, `ViewNote` (ตัวเล็กสีเทา), `ViewLink text$, url$`,
`ViewAlert text$, [kind$]` (กล่องข้อความในหน้า), `ViewToast text$, [kind$]` (ข้อความที่มุมจอสามวินาที), `ViewDivider`
และ `ViewHtml html$` สำหรับ HTML ที่เขียนเอง `kind$` เป็น `info`, `ok`, `warn` หรือ `error`
ข้อความถูก escape ให้อัตโนมัติ และเป็น UTF-8 ภาษาไทยจึงใช้ได้ตามที่เขียน

ยังมี `ViewBadge`, `ViewMetric`, `ViewSteps`, `ViewAvatar`, `ViewImage`, `ViewVideo`, `ViewAudio`, `ViewCode`,
`ViewMarkdown`, `ViewCopy`, `ViewDownload`, `ViewSpinner` และ `ViewSkeleton` ซึ่งแสดงสิ่งที่ตรงกับชื่อ
ส่วนกราฟ (`line`, `area`, `bar`, `pie`) โมดูลวาดให้เอง

```basic
DIM sales(1 TO 3) AS DOUBLE
sales(1) = 120: sales(2) = 180: sales(3) = 150
ViewChartData "ยอดขาย", sales()
ViewChart "bar", "ยอดขายรายเดือน", "ม.ค.|ก.พ.|มี.ค."
```

## ตาราง กราฟ QR และบาร์โค้ดจากแพ็กเกจอื่น

ใช้ `'$IMPORT:'viewnest_frames'` แทน `viewnest` เพื่อแสดงตารางข้อมูลของ [dataframe](https://github.com/thirawat27/dataframe) ในหน้าเว็บ
ใช้ `viewnest_codes` สำหรับ QR และบาร์โค้ดของ [codemark](https://github.com/thirawat27/codemark) ส่วน `viewnest_extra` รวมทั้งสองอย่าง
(`qbit install viewnest` ติดตั้งให้ครบแล้ว) ให้เรียกเฉพาะตัวที่ใช้ โปรแกรมจะคอมไพล์เร็วกว่า

```basic
'$IMPORT:'viewnest_extra'
$CONSOLE:ONLY
sales = DF_ParseCSV("เดือน,ยอดขาย" + CHR$(10) + "ม.ค.,120" + CHR$(10) + "ก.พ.,180")
ViewApp "ยอดขาย"
DO WHILE ViewOpen
    row = ViewFrame(sales, row, "sort|edit:2")
    ViewChartFrame "bar", "ยอดขายรายเดือน", sales, "เดือน", "ยอดขาย"
    ViewQr ViewUrl, "ที่อยู่ของหน้านี้"
    ViewBarcode Ean13Bars("885000000001"), "8850000000010"
LOOP
```

## การจัดวาง

```basic
ViewCard "รายละเอียด"    ' การ์ดพร้อมหัวข้อ จนถึง ViewEnd
ViewRow                 ' วางเรียงกันในแถว จนถึง ViewEnd
ViewColumn              ' คอลัมน์ในแถว จนถึง ViewEnd
ViewEnd
ViewEnd
ViewGrid 3              ' ช่องกว้างเท่ากัน จนถึง ViewEnd
ViewEnd
ViewDetails "เพิ่มเติม"    ' ส่วนที่กดเปิดปิดได้ จนถึง ViewEnd
ViewEnd
```

ส่วนที่ยังไม่ได้ปิดตอนจบรอบจะถูกปิดให้เอง `ViewSidebar` คือแถบด้านข้างของหน้า และ `ViewModal` คือหน้าต่างที่ซ้อนอยู่บนหน้า

```basic
edit = ViewModal("แก้ไข", edit) ' เป็น 0 เมื่อผู้ใช้ปิดหน้าต่าง
IF edit THEN
    s$ = ViewInput("ชื่อ", s$)
    ViewEnd
END IF
```

## หลายหน้าและผู้ใช้หลายคน

```basic
ViewApp "ร้านค้า"
ViewAddPage "/", "หน้าแรก"
ViewAddPage "/orders", "ใบสั่งซื้อ"
ViewAddPage "/orders/:id"
DO WHILE ViewOpen
    ViewNav ' ลิงก์ไปหน้าที่ตั้งชื่อไว้
    IF ViewPage("/orders") THEN ViewLink "ใบที่ 7", "/orders/7"
    IF ViewPage("/orders/:id") THEN ViewText "ใบที่ " + ViewParam("id")
    ' ตัวแปรธรรมดาทุกคนใช้ร่วมกัน แต่ชื่อนี้เป็นของผู้ใช้แต่ละคน
    me$ = ViewInput("ชื่อของคุณ", ViewGet("name", "ผู้มาเยือน"))
    ViewSet "name", me$
LOOP
```

## ตัวแอป

| | |
|---|---|
| `ViewApp title$, [port], [openBrowser]` | พอร์ตเริ่มต้น 8080 ใส่ `openBrowser` เป็น 0 หรือตั้ง `VIEWNEST_NO_BROWSER=1` จะพิมพ์แค่ที่อยู่ |
| `DO WHILE ViewOpen` ... `LOOP` | หนึ่งรอบต่อหน้า อีเวนต์ หรือคำขออื่น จนกว่าจะเรียก `ViewStop` |
| `ViewPoll` | เหมือนกันแต่ไม่รอ ใช้กับลูปที่ทำงานอื่นด้วย |
| `ViewTitle`, `ViewTheme "dark"`, `ViewWidth pixels` | ชื่อแท็บ ธีม (`auto` ใช้ตามเครื่องของผู้ใช้) และความกว้างสูงสุดของหน้า |
| `ViewColor "accent", "#0f766e"`, `ViewLanguage "th"` | สีของธีม และภาษาของคำที่หน้าเว็บมีให้เอง |
| `ViewCss css$`, `ViewScript js$`, `ViewEvent(name$)` | CSS สคริปต์ และองค์ประกอบที่เขียนเอง พร้อมค่าที่ส่งกลับมา |
| `ViewRefresh seconds` | รอบใหม่ทุกกี่วินาที ส่งไปทุกหน้า สำหรับค่าที่เปลี่ยนเอง |
| `ViewUpdate` | รอบใหม่สำหรับทุกหน้าทันทีที่ลูปทำงาน หลังโปรแกรมเปลี่ยนค่าเอง |
| `ViewPages` | จำนวนหน้าที่เปิดอยู่ |
| `ViewStop`, `ViewClose`, `ViewUrl` | หยุดหลังรอบนี้ หยุดทันที และที่อยู่ของแอป |

`ViewUpdate` ใช้คู่กับลูปของ `ViewPoll` ที่โปรแกรมทำงานอื่นระหว่างรอบ

```basic
DO
    IF ViewPoll THEN
        ViewProgress done / 100
    ELSEIF done < 100 THEN
        done = done + 1 ' ทำงานไปหนึ่งขั้น
        ViewUpdate
    END IF
LOOP
```

## ใช้ route ของ webnest ร่วมกัน

viewnest ใช้ `/` ที่อยู่ของ `ViewAddPage` และที่อยู่ที่ขึ้นต้นด้วย `/_vn/` คำขออื่นและอีเวนต์ของ WebSocket ที่เขียนเอง (`WebSocketRoute`)
ก็ทำให้ลูปทำงานเหมือนกัน โดย `ViewTurn` เป็น 0
จึงเขียน route ของ webnest ในลูปเดียวกันได้

```basic
DO WHILE ViewOpen
    IF NOT ViewTurn THEN
        IF Route("GET", "/api/count") THEN ReplyJson "{" + JsonPair("count", STR$(count)) + "}"
    END IF
    IF ViewButton("เพิ่ม") THEN count = count + 1
    ViewText "จำนวน:" + STR$(count)
LOOP
```

## ข้อควรรู้

- ทุกแท็บของเบราว์เซอร์เห็นแอปเดียวกันและค่าเดียวกัน เพราะมีโปรแกรมเดียวและตัวแปรชุดเดียว การเปลี่ยนแปลงในแท็บหนึ่ง
  แสดงในแท็บอื่นทันที ค่าที่เป็นของผู้ใช้แต่ละคนเก็บด้วย `ViewSet` ซึ่งอยู่ในหน่วยความจำจนโปรแกรมจบ ส่วน toast ไปเฉพาะแท็บที่คลิก (หรือไปทุกแท็บ ถ้ามาจากรอบของ `ViewRefresh` และ `ViewUpdate`)
- คลิกหนึ่งครั้งทำให้ลูปทำงานสองรอบ รอบแรกรับอีเวนต์ รอบสองวาดหน้า โค้ดที่ต้องทำครั้งเดียวต่อคลิกให้อยู่ใน `IF ViewButton(...) THEN`
- สิ่งที่ผู้ใช้พิมพ์ อัปโหลด หรือแก้ในตารางเป็นอะไรก็ได้ `accept`, `ViewRequired` และชนิดของ `ViewInput`
  เป็นเพียงตัวช่วยในเบราว์เซอร์ จึงต้องตรวจค่าก่อนนำไปใช้
- WebSocket, `POST /_vn/event` และ `POST /_vn/upload` รับเฉพาะหน้าเว็บที่มาจากที่อยู่ของโปรแกรมเอง (`Origin` ต้องตรงกับ `Host`)
  เว็บอื่นที่เปิดในเบราว์เซอร์จึงสั่งแอปไม่ได้ ถ้ามี proxy อยู่ข้างหน้า ต้องให้ส่งต่อ `Host` เดิมมาด้วย
  (nginx ใช้ `proxy_set_header Host $http_host;`)
- viewnest รับการเชื่อมต่อจากทุกที่อยู่ของเครื่องแบบเดียวกับ webnest ถ้าจะใช้นอกเครือข่ายของตัวเอง ให้วางไว้หลัง proxy ที่มี HTTPS
  และการล็อกอิน
- webnest รับการเชื่อมต่อพร้อมกันได้ 64 รายการ และหน้าที่เปิดอยู่ใช้หน้าละหนึ่งรายการ แถวและรายการที่เกิน 32,767 แสดงได้แต่เลือกไม่ได้

ทุกคำสั่งและฟังก์ชันอยู่ใน [docs/reference.md](docs/reference.md)

## การทดสอบ

`tests/cases` มีโปรแกรมที่เปิดแอปแล้วคุยกับมันผ่านการเชื่อมต่อจริงแบบที่หน้าเว็บทำ ทั้ง HTTP และ WebSocket ด้วยไคลเอนต์ `ws`
ของ QBNex (2.4.1 ขึ้นไป ใน `socket.bas`) ส่วน `frames.bas` ต้องมี [qbtest](https://github.com/thirawat27/qbtest) ด้วย
(`qbit install qbtest`) CI รันด้วย conformance runner ของ QBNex บน Windows, Linux และ macOS

## การเปลี่ยนแปลง

ดูสิ่งที่เปลี่ยนในแต่ละรุ่นได้ที่ [CHANGELOG.md](CHANGELOG.md)

## สัญญาอนุญาต

MIT
