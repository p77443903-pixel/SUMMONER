#!/usr/bin/env python3
"""Fixes Godot 4.8-stable prebuilt Android exporter bug where BOTH
androidx.core.content.FileProvider and androidx.startup.InitializationProvider
receive the duplicate authority '<package>.fileprovider'.

Replaces the second provider's authority with '<package>.androidx-startup'
inside binary AndroidManifest.xml (AXML string pool), preserving alignment.
"""

from __future__ import annotations

import struct
import sys
import zipfile


RES_STRING_POOL_TYPE = 0x0001
RES_XML_START_ELEMENT_TYPE = 0x0102
UTF8_FLAG = 1 << 8


def read_utf16_str(data: bytes, pos: int) -> tuple[str, int]:
    u16len = struct.unpack_from("<H", data, pos)[0]
    pos += 2
    if u16len & 0x8000:
        lo = struct.unpack_from("<H", data, pos)[0]
        pos += 2
        u16len = ((u16len & 0x7FFF) << 16) | lo
    end = pos + u16len * 2
    return data[pos:end].decode("utf-16-le"), end + 2  # +2 null terminator


def encode_utf16_str(text: str) -> bytes:
    encoded = text.encode("utf-16-le")
    u16len = len(encoded) // 2
    if u16len >= 0x8000:
        raise ValueError(f"String too long for simple UTF-16 length encoding: {text!r}")
    return struct.pack("<H", u16len) + encoded + b"\x00\x00"


def patch_manifest_axml(data: bytes, package_name: str) -> bytes:
    file_type, file_hdr_size, file_size = struct.unpack_from("<HHI", data, 0)
    if file_type != 0x0003:
        raise ValueError(f"Unexpected AXML file type: 0x{file_type:04x}")

    sp_pos = file_hdr_size
    sp_type, sp_hdr_size, sp_size, str_count, style_count, flags, str_start, style_start = (
        struct.unpack_from("<HHIIIIII", data, sp_pos)
    )
    if sp_type != RES_STRING_POOL_TYPE:
        raise ValueError(f"Expected string pool chunk, got 0x{sp_type:04x}")
    if flags & UTF8_FLAG:
        raise ValueError("Expected UTF-16LE AXML string pool")
    if style_count != 0:
        raise ValueError("Styled AXML string pool not supported")

    offsets = [
        struct.unpack_from("<I", data, sp_pos + sp_hdr_size + i * 4)[0]
        for i in range(str_count)
    ]
    pool_data_start = sp_pos + str_start
    strings: list[str] = []
    for off in offsets:
        s, _ = read_utf16_str(data, pool_data_start + off)
        strings.append(s)

    # Walk XML elements to find the exact string index used by
    # androidx.startup.InitializationProvider's android:authorities attribute.
    bad_authority = f"{package_name}.fileprovider"
    target_authority = f"{package_name}.androidx-startup"
    target_str_idx: int | None = None

    pos = sp_pos + sp_size
    while pos < len(data):
        chunk_type, chunk_hdr_size, chunk_size = struct.unpack_from("<HHI", data, pos)
        if chunk_type == RES_XML_START_ELEMENT_TYPE:
            elem_name_idx = struct.unpack_from("<I", data, pos + 20)[0]
            attr_start, attr_size, attr_count = struct.unpack_from("<HHH", data, pos + 24)
            elem_name = strings[elem_name_idx] if elem_name_idx < len(strings) else ""
            if elem_name == "provider":
                prov_name = None
                prov_auth_idx = None
                attr_base = pos + 16 + attr_start
                for ai in range(attr_count):
                    apos = attr_base + ai * attr_size
                    # ResXMLTree_attribute: ns(4) name(4) rawValue(4) size(2) res0(1) dataType(1) data(4) = 20 bytes
                    _, name_idx, raw_val_idx, _val_size, _val_res0, val_type, val_data = (
                        struct.unpack_from("<IIIHBBI", data, apos)
                    )
                    attr_name = strings[name_idx] if name_idx < len(strings) else ""
                    if attr_name == "name" and val_type == 0x03 and val_data < len(strings):
                        prov_name = strings[val_data]
                    elif attr_name == "authorities" and val_type == 0x03 and val_data < len(strings):
                        prov_auth_idx = val_data
                if prov_name == "androidx.startup.InitializationProvider" and prov_auth_idx is not None:
                    if strings[prov_auth_idx] == target_authority:
                        print(f"[OK] InitializationProvider already has '{target_authority}'")
                        return data
                    if strings[prov_auth_idx] == bad_authority:
                        target_str_idx = prov_auth_idx
                        print(
                            f"[FIX] Replacing InitializationProvider authority string[{prov_auth_idx}] "
                            f"'{bad_authority}' -> '{target_authority}'"
                        )
                        break
        pos += chunk_size

    if target_str_idx is None:
        raise RuntimeError("Could not locate duplicate authority on androidx.startup.InitializationProvider")

    # Sanity check: make sure FileProvider does NOT share the exact same string pool index!
    # (If it did, we would append a new string instead of modifying in place.)
    pos = sp_pos + sp_size
    file_provider_auth_idx: int | None = None
    while pos < len(data):
        chunk_type, _chunk_hdr_size, chunk_size = struct.unpack_from("<HHI", data, pos)
        if chunk_type == RES_XML_START_ELEMENT_TYPE:
            elem_name_idx = struct.unpack_from("<I", data, pos + 20)[0]
            attr_start, attr_size, attr_count = struct.unpack_from("<HHH", data, pos + 24)
            elem_name = strings[elem_name_idx] if elem_name_idx < len(strings) else ""
            if elem_name == "provider":
                prov_name = None
                prov_auth_idx = None
                attr_base = pos + 16 + attr_start
                for ai in range(attr_count):
                    apos = attr_base + ai * attr_size
                    _, name_idx, _raw_val_idx, _val_size, _val_res0, val_type, val_data = (
                        struct.unpack_from("<IIIHBBI", data, apos)
                    )
                    attr_name = strings[name_idx] if name_idx < len(strings) else ""
                    if attr_name == "name" and val_type == 0x03 and val_data < len(strings):
                        prov_name = strings[val_data]
                    elif attr_name == "authorities" and val_type == 0x03 and val_data < len(strings):
                        prov_auth_idx = val_data
                if prov_name == "androidx.core.content.FileProvider":
                    file_provider_auth_idx = prov_auth_idx
        pos += chunk_size

    if file_provider_auth_idx == target_str_idx:
        raise RuntimeError("Both providers share the exact same string index; refusing in-place overwrite")

    strings[target_str_idx] = target_authority

    # Rebuild string pool bytes cleanly with 4-byte padding.
    new_offsets: list[int] = []
    str_blob = bytearray()
    for s in strings:
        new_offsets.append(len(str_blob))
        str_blob.extend(encode_utf16_str(s))
    while len(str_blob) % 4 != 0:
        str_blob.append(0)

    new_sp_hdr = struct.pack(
        "<HHIIIIII",
        sp_type,
        sp_hdr_size,
        str_start + len(str_blob),
        str_count,
        0,
        flags,
        str_start,
        0,
    )
    offset_table = b"".join(struct.pack("<I", o) for o in new_offsets)
    header_pad = data[sp_pos + sp_hdr_size + str_count * 4 : sp_pos + str_start]
    new_sp_chunk = new_sp_hdr + offset_table + header_pad + bytes(str_blob)

    rest_of_file = data[sp_pos + sp_size :]
    new_file_size = file_hdr_size + len(new_sp_chunk) + len(rest_of_file)
    new_file_hdr = struct.pack("<HHI", file_type, file_hdr_size, new_file_size)
    return new_file_hdr + new_sp_chunk + rest_of_file


def repack_apk(src_apk: str, dst_apk: str, package_name: str) -> None:
    with zipfile.ZipFile(src_apk, "r") as zin:
        manifest_bytes = zin.read("AndroidManifest.xml")
        patched_manifest = patch_manifest_axml(manifest_bytes, package_name)

        with zipfile.ZipFile(dst_apk, "w") as zout:
            for info in zin.infolist():
                # Strip old signatures so zipalign + apksigner produce a fresh valid signature.
                upper = info.filename.upper()
                if upper.startswith("META-INF/") and upper.endswith((".SF", ".RSA", ".DSA", ".MF")):
                    continue
                payload = patched_manifest if info.filename == "AndroidManifest.xml" else zin.read(info.filename)
                out_info = zipfile.ZipInfo(info.filename, date_time=info.date_time)
                out_info.compress_type = info.compress_type
                out_info.external_attr = info.external_attr
                out_info.internal_attr = info.internal_attr
                out_info.create_system = info.create_system
                zout.writestr(out_info, payload)


def main() -> int:
    if len(sys.argv) != 4:
        print(f"Usage: {sys.argv[0]} <input.apk> <output_unsigned.apk> <package_name>", file=sys.stderr)
        return 2
    repack_apk(sys.argv[1], sys.argv[2], sys.argv[3])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
