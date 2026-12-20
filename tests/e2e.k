import std;
import http_h3 from "..";

fn main() {
    // 01: HEADERS (0x01, len=2, "ab") then DATA (0x00, len=3, "xyz") on client bidi stream 0
    var c = http_h3::new_conn(8);
    let r1 = http_h3::request_stream(c, 0, "\x01\x02ab");
    assert(r1.ok && r1.frame_type == 1 && r1.payload_len == 2 && c.headers_seen);
    let r2 = http_h3::request_stream(c, 0, "\x00\x03xyz");
    assert(r2.ok && r2.frame_type == 0 && c.data_bytes == 3);

    // 02: diagnostics for bad stream id, GOAWAY, DATA before HEADERS, forbidden H2 frame 0x02
    var c2 = http_h3::new_conn(8);
    let e1 = http_h3::request_stream(c2, 2, "\x01\x01a");
    assert(!e1.ok && e1.rc == 1 && http_h3::h3_diagnostic(e1.rc) == "invalid_client_bidi_stream_id");
    let e2 = http_h3::request_stream(c2, 8, "\x01\x01a");
    assert(!e2.ok && e2.rc == 2 && http_h3::h3_diagnostic(e2.rc) == "stream_rejected_by_goaway");
    let e3 = http_h3::request_stream(c2, 0, "\x00\x01a");
    assert(!e3.ok && e3.rc == 5 && http_h3::h3_diagnostic(e3.rc) == "unexpected_data_before_headers");
    let e4 = http_h3::request_stream(c2, 0, "\x02\x01a");
    assert(!e4.ok && e4.rc == 4 && http_h3::h3_diagnostic(e4.rc) == "forbidden_h2_frame_type");

    // 03: isolated replay on stream 4
    let r3 = http_h3::request_stream(c2, 4, "\x01\x00");
    assert(r3.ok && c2.last_stream_id == 4);
    // diagnostic coverage
    assert(http_h3::h3_diagnostic(0) == "ok");
    assert(http_h3::h3_diagnostic(1) == "invalid_client_bidi_stream_id");
    assert(http_h3::h3_diagnostic(2) == "stream_rejected_by_goaway");
    assert(http_h3::h3_diagnostic(3) == "malformed_or_truncated_h3_frame");
    assert(http_h3::h3_diagnostic(4) == "forbidden_h2_frame_type");
    assert(http_h3::h3_diagnostic(5) == "unexpected_data_before_headers");
    assert(http_h3::h3_diagnostic(99) == "unknown_h3_error");
    assert(http_h3::h3_diagnostic(-1) == "unknown_h3_error");
    // edge coverage
    let e5 = http_h3::request_stream(c2, 0, "");
    assert(!e5.ok && e5.rc == 3);
    let e6 = http_h3::request_stream(c2, 0, "\x01\x05ab");
    assert(!e6.ok && e6.rc == 3);
    let e7 = http_h3::request_stream(c2, 0, "\x04\x00");
    assert(!e7.ok && e7.rc == 4);
    let r_v2 = http_h3::request_stream(c2, 4, "\x40\x01\x00");
    assert(r_v2.ok && r_v2.frame_type == 1 && r_v2.payload_len == 0);
    print("E2E OK");
}
