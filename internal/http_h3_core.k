namespace http_h3_core;
import std;

// QUIC RFC 9000 variable-length integer decode (1/2/4/8 bytes).
inline fn decode_varint(buf: const u8[:], pos: i64&, val: i64&) -> bool {
    if pos >= buf.len { return false; }
    let first = buf[pos] as i64;
    let tag = first >> 6;
    let nbytes = 1 << tag;
    if pos + nbytes > buf.len { return false; }
    var v = first & 0x3f;
    for i in 1..nbytes {
        v = (v << 8) | (buf[pos + i] as i64);
    }
    pos += nbytes;
    val = v;
    return true;
}

inline fn is_forbidden_h2_frame(ftype: i64) -> bool {
    return ftype == 2 || ftype == 6 || ftype == 8 || ftype == 9;
}
