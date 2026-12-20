import std;
import http_h3 from "..";

fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}

fn main() {
    var idx: i64 = 0;
    let frames = ["\x01\x02hi", "\x00\x02hi", "\x02\x01x", "\x01\x05hi"];
    for sid in 0..10 {
        for fi in 4 {
            var c = http_h3::new_conn(8);
            let r = http_h3::request_stream(c, sid, frames[fi]);
            let exp = (sid % 4 == 0) && sid < 8 && fi == 0;
            let post = if exp {
                r.rc == 0 && c.headers_seen && r.payload_len == 2
            } else {
                r.rc != 0 && !c.headers_seen
            };
            law(idx, exp, r.ok, post);
            idx += 1;
        }
    }
}
