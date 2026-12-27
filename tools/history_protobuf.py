"""Protobuf wire codec for Antigravity trajectory summaries and metadata."""

import base64


def decode_varint(data, pos):
    val = 0
    shift = 0
    while True:
        b = data[pos]
        pos += 1
        val |= (b & 0x7F) << shift
        if not (b & 0x80):
            break
        shift += 7
    return val, pos


def encode_varint(val):
    out = bytearray()
    while True:
        towrite = val & 0x7F
        val >>= 7
        if val > 0:
            out.append(towrite | 0x80)
        else:
            out.append(towrite)
            break
    return bytes(out)


def encode_length_delimited(field_number, data):
    key = (field_number << 3) | 2
    return encode_varint(key) + encode_varint(len(data)) + data


def encode_varint_field(field_number, val):
    key = (field_number << 3) | 0
    return encode_varint(key) + encode_varint(val)


def parse_trajectory_summaries(data):
    entries = []
    pos = 0
    while pos < len(data):
        try:
            tag_var, pos = decode_varint(data, pos)
            field = tag_var >> 3
            wire = tag_var & 0x07

            if field == 1 and wire == 2:
                length, pos = decode_varint(data, pos)
                entry_bytes = data[pos : pos + length]
                pos += length

                uuid_val = None
                meta_b64 = None
                field2_val = None
                other_fields = []

                sub_pos = 0
                while sub_pos < len(entry_bytes):
                    sub_tag, sub_pos = decode_varint(entry_bytes, sub_pos)
                    sub_field = sub_tag >> 3
                    sub_wire = sub_tag & 0x07

                    if sub_field == 1 and sub_wire == 2:
                        length, sub_pos = decode_varint(entry_bytes, sub_pos)
                        uuid_val = entry_bytes[sub_pos : sub_pos + length].decode(
                            "utf-8"
                        )
                        sub_pos += length
                    elif sub_field == 2 and sub_wire == 2:
                        length, sub_pos = decode_varint(entry_bytes, sub_pos)
                        meta_bytes = entry_bytes[sub_pos : sub_pos + length]
                        sub_pos += length

                        m_pos = 0
                        while m_pos < len(meta_bytes):
                            m_tag, m_pos = decode_varint(meta_bytes, m_pos)
                            m_field = m_tag >> 3
                            m_wire = m_tag & 0x07

                            if m_field == 1 and m_wire == 2:
                                l_str, m_pos = decode_varint(meta_bytes, m_pos)
                                meta_b64 = meta_bytes[m_pos : m_pos + l_str].decode(
                                    "utf-8"
                                )
                                m_pos += l_str
                            elif m_field == 2 and m_wire == 0:
                                field2_val, m_pos = decode_varint(meta_bytes, m_pos)
                            else:
                                if m_wire == 0:
                                    _, m_pos = decode_varint(meta_bytes, m_pos)
                                elif m_wire == 2:
                                    l_s, m_pos = decode_varint(meta_bytes, m_pos)
                                    m_pos += l_s
                    else:
                        if sub_wire == 0:
                            v, sub_pos = decode_varint(entry_bytes, sub_pos)
                            other_fields.append((sub_field, sub_wire, v))
                        elif sub_wire == 2:
                            length, sub_pos = decode_varint(entry_bytes, sub_pos)
                            v = entry_bytes[sub_pos : sub_pos + length]
                            sub_pos += length
                            other_fields.append((sub_field, sub_wire, v))

                if uuid_val:
                    entries.append(
                        {
                            "uuid": uuid_val,
                            "meta_b64": meta_b64,
                            "field2": field2_val,
                            "other_fields": other_fields,
                        }
                    )
            else:
                if wire == 0:
                    _, pos = decode_varint(data, pos)
                elif wire == 2:
                    length, pos = decode_varint(data, pos)
                    pos += length
        except (IndexError, ValueError, UnicodeDecodeError):
            break
    return entries


def serialize_trajectory_summaries(entries):
    out = bytearray()
    for entry in entries:
        wrapper_bytes = bytearray()
        if entry["meta_b64"] is not None:
            wrapper_bytes.extend(
                encode_length_delimited(1, entry["meta_b64"].encode("utf-8"))
            )
        if entry["field2"] is not None:
            wrapper_bytes.extend(encode_varint_field(2, entry["field2"]))

        entry_bytes = bytearray()
        entry_bytes.extend(encode_length_delimited(1, entry["uuid"].encode("utf-8")))
        entry_bytes.extend(encode_length_delimited(2, bytes(wrapper_bytes)))
        for field, wire, val in entry["other_fields"]:
            if wire == 0:
                entry_bytes.extend(encode_varint_field(field, val))
            elif wire == 2:
                entry_bytes.extend(encode_length_delimited(field, val))

        out.extend(encode_length_delimited(1, bytes(entry_bytes)))
    return bytes(out)


def encode_timestamp(seconds, nanos=0):
    return encode_varint_field(1, seconds) + encode_varint_field(2, nanos)


def build_workspace_msg():
    w_sub = encode_length_delimited(1, b"kleinbem/nix") + encode_length_delimited(
        2, b"https://github.com/kleinbem/nix.git"
    )
    return (
        encode_length_delimited(
            1, b"file:///home/martin/Develop/github.com/kleinbem/nix"
        )
        + encode_length_delimited(
            2, b"file:///home/martin/Develop/github.com/kleinbem/nix"
        )
        + encode_length_delimited(3, w_sub)
        + encode_length_delimited(4, b"main")
    )


def build_trajectory_metadata_b64(uuid, title, steps_count, start_sec, mod_sec):
    workspace_msg = build_workspace_msg()
    metadata_bytes = (
        encode_length_delimited(1, title.encode("utf-8"))
        + encode_varint_field(2, steps_count)
        + encode_length_delimited(3, encode_timestamp(mod_sec))
        + encode_length_delimited(4, uuid.encode("utf-8"))
        + encode_varint_field(5, 1)
        + encode_length_delimited(7, encode_timestamp(start_sec))
        + encode_length_delimited(9, workspace_msg)
        + encode_length_delimited(10, encode_timestamp(mod_sec))
    )
    return base64.b64encode(metadata_bytes).decode("utf-8")


