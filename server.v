module main

import net
import net.urllib
import db.mysql

const port = 8120

// ========================
// MAIN
// ========================

fn main() {

	db := mysql.connect(
		mysql.Config{
			host: 'localhost'
			username: 'cocozip'
			password: 'BB4-QerHVORyNIzr'
			dbname: 'zipcode_db'
		}
	) or {
		println('DB connect error')
		return
	}

	mut listener := net.listen_tcp(.ip, ':${port}') or {
		println('listen error')
		return
	}

	println('V ZIP Server http://127.0.0.1:${port}')

	for {

		mut conn := listener.accept() or {
			continue
		}

		handle_conn(mut conn, db)
	}
}

// ========================
// HTTP handler
// ========================

fn handle_conn(mut conn net.TcpConn, db mysql.DB) {

	req := conn.read_line()

	if req.len == 0 {
		conn.close() or {}
		return
	}

	// ヘッダ読み捨て
	for {
		line := conn.read_line()
		if line.len <= 2 {
			break
		}
	}

	mut query := ""

	parts := req.split(" ")

	if parts.len >= 2 {

		url := parts[1]

		if url.contains("?") {
			tmp := url.split("?")
			query = tmp[1]
		}
	}

	params := urllib.parse_query(query) or { urllib.Values{} }

	addr := params.get('addr') or { '' }
	zip := params.get('zip') or { '' }

	mut rows := ""

	if addr != "" {

		query_sql := "SELECT zipcode,prefectures,city,town FROM zipcode WHERE CONCAT(prefectures,city,town) LIKE '%${addr}%' LIMIT 50"

		res := db.query(query_sql) or {
			send(mut conn, html_page("DB error"))
			return
		}

		for r in res.rows() {

			z := '${r.vals[0][0..3]}-${r.vals[0][3..7]}'
			full := '${r.vals[1]}${r.vals[2]}${r.vals[3]}'

			rows += html_row(z, full)
		}

	} else if zip != "" {

		query_sql := "SELECT zipcode,prefectures,city,town FROM zipcode WHERE zipcode LIKE '${zip}%' LIMIT 50"

		res := db.query(query_sql) or {
			send(mut conn, html_page("DB error"))
			return
		}

		for r in res.rows() {

			z := '${r.vals[0][0..3]}-${r.vals[0][3..7]}'
			full := '${r.vals[1]}${r.vals[2]}${r.vals[3]}'

			rows += html_row(z, full)
		}

	} else {

		query_sql := "SELECT zipcode,prefectures,city,town FROM zipcode ORDER BY RAND() LIMIT 10"

		res := db.query(query_sql) or {
			send(mut conn, html_page("DB error"))
			return
		}

		for r in res.rows() {

			z := '${r.vals[0][0..3]}-${r.vals[0][3..7]}'
			full := '${r.vals[1]}${r.vals[2]}${r.vals[3]}'

			rows += html_row(z, full)
		}
	}

	send(mut conn, html_page(rows))
}

// ========================
// HTTP RESPONSE
// ========================

fn send(mut conn net.TcpConn, body string) {

	resp :=
'HTTP/1.1 200 OK
Content-Type: text/html; charset=utf-8
Content-Length: ${body.len}

${body}'

	conn.write_string(resp) or {}
	conn.close() or {}
}

// ========================
// HTML ROW
// ========================

fn html_row(zip string, addr string) string {
    // 文字列補間は $ を使用
    encoded_addr := urllib.query_escape(addr)
    map_url := 'https://www.google.com/maps/search/' + encoded_addr
    ai_url := 'https://chatgpt.com/?q=' + encoded_addr + urllib.query_escape(' について詳しく教えて')

    // 郵便番号のハイフン表示
    display_zip := if zip.len >= 7 { '${zip[0..3]}-${zip[3..7]}' } else { zip }

    return '
    <tr>
        <td><span class="zip">〒${display_zip}</span></td>
        <td><span class="addr">${addr}</span></td>
        <td>
            <div class="btn-box">
                <a class="action-btn maps-btn" target="_blank" href="${map_url}">MAP</a>
                <a class="action-btn ai-btn" target="_blank" href="${ai_url}">AI</a>
            </div>
        </td>
    </tr>'
}

// ========================
// HTML PAGE
// ========================

fn html_page(rows string) string {

return '
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">

<title>V DB サービス</title>

<link rel="icon" href="https://vlang.io/img/v-logo.png">

<style>

body { margin:0;font-family:sans-serif;background:#f0f2f5; }

.header {
background:#1a1a1a;
color:white;
padding:0 20px;
display:flex;
align-items:center;
justify-content:space-between;
height:65px;
}

.container { padding:40px;max-width:1000px;margin:auto; }

.search-row { display:flex;gap:20px;margin-bottom:20px; }

.card {
background:white;
padding:25px;
border-radius:8px;
box-shadow:0 4px 6px rgba(0,0,0,0.1);
flex:1;
}

input{
width:100%;
box-sizing:border-box;
padding:12px;
border:1px solid #ddd;
border-radius:4px;
}

button.search-btn{
width:100%;
padding:12px;
background:#339933;
color:white;
border:none;
border-radius:4px;
cursor:pointer;
font-weight:bold;
margin-top:10px;
}

button.search-btn:hover{
background:#2b822b;
}

table{
width:100%;
border-collapse:collapse;
margin-top:20px;
}

td{
border-bottom:1px solid #eee;
padding:12px;
vertical-align:middle;
}

.zip{
font-family:monospace;
font-weight:bold;
color:#5e5086;
}

.addr{
font-size:1.1rem;
}

.btn-box{
display:flex;
gap:8px;
justify-content:flex-end;
}

.action-btn{
display:inline-flex;
align-items:center;
gap:6px;
padding:8px 14px;
border-radius:6px;
text-decoration:none;
font-size:13px;
font-weight:bold;
color:white;
}

.maps-btn{background:#ea4335;}
.ai-btn{background:#10a37f;}

.nav-btn {
display:inline-flex;
align-items:center;
padding:6px 16px;
margin-right:12px;
border-radius:20px;
text-decoration:none;
font-size:13px;
font-weight:bold;
color:white;
border:1px solid rgba(255,255,255,0.4);
background:rgba(255,255,255,0.1);
transition:all .2s ease;
}

.nav-btn:hover{
background:white;
color:#007d9c;
transform:translateY(-1px);
}

</style>

</head>

<body>

<div class="header">
    <div style="display:flex; align-items:center;">
        <img src="https://vlang.io/img/v-logo.png" style="height:40px;margin-right:15px;border-radius:4px;" alt="V">
        <span style="font-size:2rem; font-weight:bold;">V DB サービス</span>
    </div>

    <div style="display:flex; align-items:center;">
        <a href="https://ja.wikipedia.org/wiki/V%E8%A8%80%E8%AA%9E" target="_blank" class="nav-btn">Info</a>
        <a href="/docs/readme.html" class="nav-btn">ReadMe</a>
        <img src="https://sv1.etech21.net/assets/eTech21.png" style="height:35px;margin-right:10px;" alt="e-Tech21 Logo">
        <span style="font-size:1.5rem;color:#ccc;">e-Tech21.net</span>
    </div>
</div>

<div class="container">

<div class="search-row">

<div class="card">
<h2>住所検索</h2>
<form>
<input name="addr" placeholder="新宿区歌舞伎町">
<button class="search-btn">住所から調べる</button>
</form>
</div>

<div class="card">
<h2>郵便番号検索</h2>
<form>
<input name="zip" placeholder="1600021">
<button class="search-btn">番号から調べる</button>
</form>
</div>

</div>

<div class="card">

<h2>検索結果</h2>

<table>

${rows}

</table>

</div>

</div>

</body>
</html>
'
}
