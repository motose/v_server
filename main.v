import db.mysql

fn main() {

    mut db := mysql.connect(
        mysql.Config{
            host: "localhost"
            port: 3306
            username: "cocozip"
            password: "BB4-QerHVORyNIzr"
            dbname: "zipcode_db"
        }
    ) or {
        panic(err)
    }

    mut res := db.query("SELECT zipcode,prefectures,city,town FROM zipcode ORDER BY RAND() LIMIT 10") or {
        panic(err)
    }

    rows := res.rows()

    for row in rows {

        println("ZIP  : ${row.vals[0]}")
        println("PREF : ${row.vals[1]}")
        println("CITY : ${row.vals[2]}")
        println("TOWN : ${row.vals[3]}")
    }

    db.close() or { panic(err) }
}
