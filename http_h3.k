namespace http_h3;
import std;
import .internal.http_h3_core;

struct H3Conn {
    goaway_id:      i64  = -1,
    headers_seen:   bool = false,
    data_bytes:     i64  = 0,
    last_stream_id: i64  = -1,
}

struct H3Result {
    ok:          bool = false,
    rc:          i64  = 0,
    frame_type:  i64  = 0,
    payload_len: i64  = 0,
    stream_id:   i64  = 0,
}

inline fn new_conn(goaway_id: i64) -> H3Conn {
    return H3Conn { goaway_id: goaway_id, .. };
}

inline fn h3_diagnostic(rc: i64) -> const u8[:] {
    if rc == 0 { return "ok"; }
    if rc == 1 { return "invalid_client_bidi_stream_id"; }
    if rc == 2 { return "stream_rejected_by_goaway"; }
    if rc == 3 { return "malformed_or_truncated_h3_frame"; }
    if rc == 4 { return "forbidden_h2_frame_type"; }
    if rc == 5 { return "unexpected_data_before_headers"; }
    return "unknown_h3_error";
}

inline fn request_stream(conn: H3Conn&, stream_id: i64, frame: const u8[:]) -> H3Result {
    if stream_id < 0 || (stream_id % 4) != 0 {
        return H3Result { ok: false, rc: 1, stream_id: stream_id, .. };
    }
    if conn.goaway_id >= 0 && stream_id >= conn.goaway_id {
        return H3Result { ok: false, rc: 2, stream_id: stream_id, .. };
    }
    var pos:   i64 = 0;
    var ftype: i64 = 0;
    var flen:  i64 = 0;
    if !http_h3_core::decode_varint(frame, pos, ftype) || !http_h3_core::decode_varint(frame, pos, flen) {
        return H3Result { ok: false, rc: 3, stream_id: stream_id, .. };
    }
    if flen < 0 || pos + flen != frame.len {
        return H3Result { ok: false, rc: 3, stream_id: stream_id, .. };
    }
    if http_h3_core::is_forbidden_h2_frame(ftype) {
        return H3Result { ok: false, rc: 4, frame_type: ftype, stream_id: stream_id, .. };
    }
    if ftype == 0 {
        if !conn.headers_seen {
            return H3Result { ok: false, rc: 5, frame_type: ftype, stream_id: stream_id, .. };
        }
        conn.data_bytes += flen;
    } else if ftype == 1 {
        conn.headers_seen = true;
    } else if ftype == 4 || ftype == 7 {
        // SETTINGS / GOAWAY not allowed on request stream
        return H3Result { ok: false, rc: 4, frame_type: ftype, stream_id: stream_id, .. };
    }
    conn.last_stream_id = stream_id;
    return H3Result { ok: true, rc: 0, frame_type: ftype, payload_len: flen, stream_id: stream_id };
}
