# viewnest

ทำแอปที่หน้าจอเป็นหน้าเว็บแต่ตรรกะเขียนด้วย BASIC ของ [QBNex](https://github.com/thirawat27/QBNex)
มีปุ่ม ช่องกรอก ตัวเลือก รายการ ตาราง แถบความคืบหน้า และข้อความแจ้งเตือน ที่อัปเดตในเบราว์เซอร์ทันที
เขียนด้วยภาษา QBNex ล้วน ทำงานบน [webnest](https://github.com/thirawat27/webnest) ไฟล์เดียว ไม่มีไลบรารีภายนอก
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

```sh
qb run examples/todo.bas
```

## ทำงานอย่างไร

1. เบราว์เซอร์ขอหน้า `/` ลูปทำงานหนึ่งรอบ แล้ววิดเจ็ตสร้างหน้าเว็บขึ้นมา จากนั้นหน้าเว็บเปิด WebSocket มาที่โปรแกรม (`/_vn/ws`)
2. การคลิก การแก้ค่า หรือการกด Enter ในหน้าเว็บจะถูกส่งมาที่โปรแกรมทาง WebSocket
3. ลูปทำงานหนึ่งรอบพร้อมอีเวนต์นั้น (`ViewButton` ได้ -1, `ViewInput` ได้ข้อความใหม่ ฯลฯ) แล้วทำอีกรอบเพื่อวาดหน้าตามสถานะใหม่
   HTML ชุดใหม่จะส่งไปที่หน้านั้นและทุกหน้าที่เปิดอยู่
4. โปรแกรมวาดหน้าเองได้โดยไม่ต้องรอให้หน้าเว็บขอ: `ViewRefresh` ทุกกี่วินาที และ `ViewUpdate` เมื่อโปรแกรมเปลี่ยนค่าเอง

เบราว์เซอร์จะเก็บโฟกัสและตำแหน่งเคอร์เซอร์ไว้ที่เดิม ข้อความที่กำลังพิมพ์จะส่งไปเมื่อหยุดพิมพ์ การพิมพ์จึงรู้สึกเป็นปกติ
อีเวนต์ส่งไปทีละอันตามลำดับ ถ้าการเชื่อมต่อหลุด (รีสตาร์ตโปรแกรม หรือเครื่องหลับ) หน้าเว็บจะจางลงและเชื่อมต่อใหม่เอง
ถ้าใช้ WebSocket ไม่ได้ (เบราว์เซอร์เก่า หรือ proxy ที่ไม่ส่งต่อ WebSocket) หน้าเว็บจะส่งอีเวนต์เป็น `POST /_vn/event`
และขอรอบของ `ViewRefresh` เอง แบบเดียวกับ viewnest 0.1

## วิดเจ็ต

| | |
|---|---|
| `IF ViewButton("บันทึก", [style$]) THEN` | `style$` เป็น `"primary"`, `"danger"` หรือ `""` |
| `s$ = ViewInput("ชื่อ", s$, [kind$])` | `kind$` เป็น `text`, `password`, `number`, `email`, `date`, `time`, `search`, `tel`, `url`, `color` |
| `s$ = ViewTextArea("บันทึก", s$, [rows])` | หลายบรรทัด |
| `ok = ViewCheck("ยอมรับ", ok)` | -1 หรือ 0 |
| `n = ViewSelect("จังหวัด", "กรุงเทพ\|ภูเก็ต", n)` | รายการแบบกดเปิด 1 คือตัวแรก 0 คือยังไม่เลือก |
| `n = ViewRadio("ขนาด", "S\|M\|L", n)` | แสดงทุกตัวเลือก |
| `v# = ViewSlider("เสียง", v#, 0, 100, [step])` | แถบเลื่อน |
| `row = ViewTable("สินค้า\|ราคา>", cells$(), rows, row)` | `cells$(แถว, คอลัมน์)` คลิกเพื่อเลือกแถว `>` ชิดขวา |
| `i = ViewList(items$(), count, i)` | คลิกเพื่อเลือก 1 คือตัวแรก |
| `ViewProgress fraction, [text$]` | 0 ถึง 1 ค่าติดลบคือกำลังทำงานแบบไม่รู้เวลาจบ |

`ViewChanged` เป็น -1 เมื่อวิดเจ็ตที่เพิ่งวาดถูกเปลี่ยนในรอบนี้ ส่วน `ViewEntered` เป็น -1 เมื่อกด Enter ใน `ViewInput` ที่เพิ่งวาด
ถ้ามีวิดเจ็ตสองตัวที่ชื่อเหมือนกันต้องตั้งชื่อให้ เช่น `ViewId "delete" + STR$(i)`

## ข้อความและการแจ้งเตือน

`ViewHeading text$, [level]`, `ViewText`, `ViewNote` (ตัวเล็กสีเทา), `ViewLink text$, url$`,
`ViewAlert text$, [kind$]` (กล่องข้อความในหน้า), `ViewToast text$, [kind$]` (ข้อความที่มุมจอสามวินาที), `ViewDivider`
และ `ViewHtml html$` สำหรับ HTML ที่เขียนเอง `kind$` เป็น `info`, `ok`, `warn` หรือ `error`
ข้อความถูก escape ให้อัตโนมัติ และเป็น UTF-8 ภาษาไทยจึงใช้ได้ตามที่เขียน

## การจัดวาง

```basic
ViewCard "รายละเอียด"    ' การ์ดพร้อมหัวข้อ จนถึง ViewEnd
ViewRow                 ' วางเรียงกันในแถว จนถึง ViewEnd
ViewColumn              ' คอลัมน์ในแถว จนถึง ViewEnd
ViewEnd
```

ส่วนที่ยังไม่ได้ปิดตอนจบรอบจะถูกปิดให้เอง

## ตัวแอป

| | |
|---|---|
| `ViewApp title$, [port], [openBrowser]` | พอร์ตเริ่มต้น 8080 ใส่ `openBrowser` เป็น 0 หรือตั้ง `VIEWNEST_NO_BROWSER=1` จะพิมพ์แค่ที่อยู่ |
| `DO WHILE ViewOpen` ... `LOOP` | หนึ่งรอบต่อหน้า อีเวนต์ หรือคำขออื่น จนกว่าจะเรียก `ViewStop` |
| `ViewPoll` | เหมือนกันแต่ไม่รอ ใช้กับลูปที่ทำงานอื่นด้วย |
| `ViewTitle`, `ViewTheme "dark"`, `ViewWidth pixels` | ชื่อแท็บ ธีม และความกว้างสูงสุดของหน้า |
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

viewnest ใช้ `/`, `/_vn/ws` และ `/_vn/event` คำขออื่นและอีเวนต์ของ WebSocket ที่เขียนเอง (`WebSocketRoute`)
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
  แสดงในแท็บอื่นทันที ส่วน toast ไปเฉพาะแท็บที่คลิก (หรือไปทุกแท็บ ถ้ามาจากรอบของ `ViewRefresh` และ `ViewUpdate`)
- คลิกหนึ่งครั้งทำให้ลูปทำงานสองรอบ รอบแรกรับอีเวนต์ รอบสองวาดหน้า โค้ดที่ต้องทำครั้งเดียวต่อคลิกให้อยู่ใน `IF ViewButton(...) THEN`
- WebSocket และ `POST /_vn/event` รับเฉพาะหน้าเว็บที่มาจากที่อยู่ของโปรแกรมเอง (`Origin` ต้องตรงกับ `Host`)
  เว็บอื่นที่เปิดในเบราว์เซอร์จึงสั่งแอปไม่ได้ ถ้ามี proxy อยู่ข้างหน้า ต้องให้ส่งต่อ `Host` เดิมมาด้วย
  (nginx ใช้ `proxy_set_header Host $http_host;`)
- viewnest รับการเชื่อมต่อจากทุกที่อยู่ของเครื่องแบบเดียวกับ webnest ถ้าจะใช้นอกเครือข่ายของตัวเอง ให้วางไว้หลัง proxy ที่มี HTTPS
  และการล็อกอิน

ทุกคำสั่งและฟังก์ชันอยู่ใน [docs/reference.md](docs/reference.md)

## การทดสอบ

`tests/cases` มีโปรแกรมที่เปิดแอปแล้วคุยกับมันผ่านการเชื่อมต่อจริงแบบที่หน้าเว็บทำ ทั้ง HTTP และ WebSocket ด้วยไคลเอนต์ `ws`
ของ QBNex (2.4.1 ขึ้นไป ใน `socket.bas`) CI รันด้วย conformance runner ของ QBNex บน Windows, Linux และ macOS

## การเปลี่ยนแปลง

- **0.3.0**: ปฏิเสธคำสั่งที่มาจากเว็บอื่น (`403`) ถ้ามีพร็อกซีอยู่ข้างหน้าต้องส่ง `Host` ต่อมาด้วย `ViewUpdate` วาดไม่เกินราว 30 ครั้งต่อวินาที
  ไม่รับตัวเลือกที่ไม่มีอยู่ และแถวที่เกิน 32,767 แสดงได้แต่เลือกไม่ได้ ต้องใช้ QBNex 2.6.2 ขึ้นไป
- **0.2.0**: หน้าเว็บกับโปรแกรมคุยกันทาง WebSocket (webnest 0.2) ทุกหน้าที่เปิดอยู่เห็นการเปลี่ยนแปลงทันที `ViewRefresh`
  ส่งจากโปรแกรม มี `ViewUpdate` และ `ViewPages` เพิ่ม หน้าเว็บเชื่อมต่อใหม่เองเมื่อหลุด และใช้ `POST /_vn/event` แทนเมื่อไม่มี WebSocket
- **0.1.0**: รุ่นแรก

## สัญญาอนุญาต

MIT
