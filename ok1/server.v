module main

import net
import net.urllib
import db.mysql

const port = 8120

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

	println('V DB サービス http://127.0.0.1:${port}')

	for {

		mut conn := listener.accept() or {
			println('accept error')
			continue
		}

		handle_conn(mut conn, db)
	}
}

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
			println('SQL error')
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

fn send(mut conn net.TcpConn, body string) {

	resp :=
'HTTP/1.1 200 OK
Content-Type: text/html; charset=utf-8
Content-Length: ${body.len}

${body}'

	conn.write_string(resp) or {}
	conn.close() or {}
}

fn html_row(zip string, addr string) string {

	map_url := 'https://maps.google.com/?q=${urllib.query_escape(addr)}'
	ai_url := 'https://chat.openai.com/?q=${urllib.query_escape(addr)}'

	return '
<div class="row">
<div class="zip">〒${zip}</div>
<div class="addr">${addr}</div>
<div class="btns">
<a class="map" target="_blank" href="${map_url}">MAP</a>
<a class="ai" target="_blank" href="${ai_url}">AI</a>
</div>
</div>'
}

fn html_page(rows string) string {

return '
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">

<title>V DB サービス</title>

<link rel="icon" href="https://vlang.io/img/v-logo.png">

<style>

body{
font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto;
background:#f3f6fb;
margin:0;
}

header{
background:white;
border-bottom:1px solid #e5e7eb;
padding:14px 20px;
display:flex;
align-items:center;
gap:10px;
font-size:20px;
font-weight:600;
}

header img{
height:28px;
}

.container{
max-width:1000px;
margin:auto;
padding:20px;
}

.cards{
display:flex;
gap:20px;
margin-bottom:20px;
}

.card{
flex:1;
background:white;
padding:18px;
border-radius:10px;
border:1px solid #e5e7eb;
}

input{
width:100%;
padding:10px;
border:1px solid #d1d5db;
border-radius:6px;
}

button{
margin-top:10px;
padding:10px;
width:100%;
border:none;
border-radius:6px;
background:#2563eb;
color:white;
}

.results{
background:white;
padding:16px;
border-radius:10px;
border:1px solid #e5e7eb;
}

.row{
display:flex;
align-items:center;
padding:8px 0;
border-bottom:1px solid #eee;
}

.zip{
width:120px;
font-weight:600;
}

.addr{
flex:1;
}

.btns a{
margin-left:8px;
padding:4px 8px;
border-radius:6px;
text-decoration:none;
color:white;
font-size:12px;
}

.map{background:#22c55e;}
.ai{background:#f59e0b;}

</style>
</head>

<body>

<header>
<img src="https://vlang.io/img/v-logo.png">
V DB サービス
</header>

<div class="container">

<div class="cards">

<div class="card">
<form>
住所検索
<input name="addr" placeholder="例：東京都">
<button>検索</button>
</form>
</div>

<div class="card">
<form>
郵便番号検索
<input name="zip" placeholder="例：100">
<button>検索</button>
</form>
</div>

</div>

<div class="results">

${rows}

</div>

</div>

</body>
</html>
'
}
