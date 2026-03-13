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
		panic(err)
	}

	mut listener := net.listen_tcp(.ip6, ':${port}') or {
		panic(err)
	}

	println('V ZIP Server http://127.0.0.1:${port}')

	for {
		mut conn := listener.accept() or { continue }
		go handle_conn(mut conn, db)
	}
}

fn handle_conn(mut conn net.TcpConn, db mysql.DB) {

	req_line := conn.read_line()

	if req_line.len == 0 {
		conn.close() or {}
		return
	}

	mut path := "/"
	mut query := ""

	parts := req_line.split(" ")

	if parts.len >= 2 {

		url := parts[1]

		if url.contains("?") {
			tmp := url.split("?")
			path = tmp[0]
			query = tmp[1]
		} else {
			path = url
		}
	}

	params := urllib.parse_query(query) or { urllib.Values{} }

        addr := params.get('addr') or { '' }
        zip := params.get('zip') or { '' }

	mut rows := ""

	if addr != "" {

		query_sql := "SELECT zipcode,prefectures,city,town FROM zipcode WHERE CONCAT(prefectures,city,town) LIKE '%${addr}%' LIMIT 50"

		res := db.query(query_sql) or { panic(err) }

		for r in res.rows() {

			z := '${r.vals[0][0..3]}-${r.vals[0][3..7]}'
			full := '${r.vals[1]}${r.vals[2]}${r.vals[3]}'

			rows += html_row(z, full)
		}

	} else if zip != "" {

		query_sql := "SELECT zipcode,prefectures,city,town FROM zipcode WHERE zipcode LIKE '${zip}%' LIMIT 50"

		res := db.query(query_sql) or { panic(err) }

		for r in res.rows() {

			z := '${r.vals[0][0..3]}-${r.vals[0][3..7]}'
			full := '${r.vals[1]}${r.vals[2]}${r.vals[3]}'

			rows += html_row(z, full)
		}

	} else {

		query_sql := "SELECT zipcode,prefectures,city,town FROM zipcode ORDER BY RAND() LIMIT 10"

		res := db.query(query_sql) or { panic(err) }

		for r in res.rows() {

			z := '${r.vals[0][0..3]}-${r.vals[0][3..7]}'
			full := '${r.vals[1]}${r.vals[2]}${r.vals[3]}'

			rows += html_row(z, full)
		}
	}

	body := html_page(rows)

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
</div>
'
}

fn html_page(rows string) string {

return '
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<title>ZIP Search</title>

<link rel="icon" href="https://dart.dev/assets/img/logo/dart-192.svg">

<style>

body{
font-family:system-ui;
background:#f4f6f8;
margin:0;
}

header{
background:#1976d2;
color:white;
padding:16px;
font-size:20px;
}

.container{
max-width:900px;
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
padding:16px;
border-radius:8px;
box-shadow:0 2px 6px rgba(0,0,0,0.1);
}

input{
width:100%;
padding:10px;
margin-top:10px;
border:1px solid #ccc;
border-radius:4px;
}

button{
margin-top:10px;
padding:10px;
width:100%;
background:#1976d2;
color:white;
border:none;
border-radius:4px;
cursor:pointer;
}

.results{
background:white;
padding:16px;
border-radius:8px;
box-shadow:0 2px 6px rgba(0,0,0,0.1);
}

.row{
display:flex;
align-items:center;
padding:8px 0;
border-bottom:1px solid #eee;
}

.zip{
width:120px;
font-weight:bold;
}

.addr{
flex:1;
}

.btns a{
margin-left:8px;
padding:4px 8px;
border-radius:4px;
text-decoration:none;
color:white;
font-size:12px;
}

.map{
background:#4caf50;
}

.ai{
background:#ff9800;
}

</style>
</head>

<body>

<header>
郵便番号検索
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
