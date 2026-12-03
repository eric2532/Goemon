"""Guarded offline decoder extensions proved by intact original source copies.

Never writes the original client or its key/stream tables. Only the preparer's
in-memory decoder cache changes after both original payloads are SHA-verified.
"""
import hashlib
import json
from pathlib import Path
import struct

MANIFEST = Path(__file__).with_name("crossgate_pet_source_streams.json")


def _raw(cg, entry):
    pack, graphic = entry["pack"], entry["graphic"]
    record = cg.graphic_record(pack, graphic)
    primary = cg.SOURCE / cg.GAME_PACKS[pack][1].replace("Info", "").replace("info", "")
    paths = [primary, primary.with_suffix(".bin2")]
    offset = 0 if record[1] in (-1, 1) else abs(record[1])
    length = record[2]
    candidates = paths[::-1] if record[1] < 0 else paths
    override = cg.graphic_locations().get(pack, {}).get(str(graphic))
    if override:
        candidates = [paths[override[0]]]
        offset = override[1]
        length = override[2] if len(override) == 3 else length
    if list(record[5:7]) != entry["dimensions"]:
        raise ValueError(f"Original dimensions changed: {pack}:{graphic}")
    for path in candidates:
        if not path.is_file() or offset + length > path.stat().st_size:
            continue
        with path.open("rb") as stream:
            stream.seek(offset)
            raw = stream.read(length)
        if hashlib.sha256(raw).hexdigest() == entry["raw_sha256"]:
            return raw
    raise ValueError(f"Pinned original payload unavailable: {pack}:{graphic}")


def _plaintext(cg, raw):
    if raw[:2] == b"RD":
        return raw
    magic = raw[:2].hex()
    key = cg.resource_keys().get(magic)
    if key is not None:
        return cg.rc4(raw, key)
    stream = cg.resource_streams().get(magic, b"")
    if len(stream) < len(raw):
        raise ValueError("The independent intact copy cannot require this new extension")
    return bytes(a ^ b for a, b in zip(raw, stream))


def apply_source_stream_extensions(cg, manifest_path=MANIFEST):
    """Verify intact duplicate compressed bytes before extending a decoder stream."""
    reports = []
    for entry in json.loads(Path(manifest_path).read_text())["extensions"]:
        current = cg.resource_streams().get(entry["magic"], b"")
        base = current[:entry["base_length"]]
        if len(base) != entry["base_length"] or hashlib.sha256(base).hexdigest() != entry["base_sha256"]:
            raise ValueError("Original decoder stream prefix changed")
        intact = _plaintext(cg, _raw(cg, entry["intact"]))
        encrypted = _raw(cg, entry["encrypted"])
        if hashlib.sha256(intact).hexdigest() != entry["intact_plaintext_sha256"]:
            raise ValueError("Independent plaintext source changed")
        if len(intact) != len(encrypted) or len(encrypted) != entry["length"]:
            raise ValueError("Compressed source-copy lengths differ")
        known = bytes(a ^ b for a, b in zip(encrypted, base))
        # Bytes3/12 are unused source header fields and may legitimately differ.
        # Every known compressed pixel/palette byte must be identical.
        if known[:2] != b"RD" or known[20:] != intact[20:len(base)]:
            raise ValueError("The source copies do not share the known compressed payload")
        extension = bytes(a ^ b for a, b in zip(encrypted[len(base):], intact[len(base):]))
        proposed = base + extension
        if extension.hex() != entry["extension_hex"] or hashlib.sha256(proposed).hexdigest() != entry["sha256"]:
            raise ValueError("Decoder extension differs from the intact source proof")
        recovered = bytes(a ^ b for a, b in zip(encrypted, proposed))
        dimensions = tuple(entry["encrypted"]["dimensions"])
        if struct.unpack_from("<II", recovered, 4) != dimensions or recovered[20:] != intact[20:]:
            raise ValueError("Recovered original compressed payload differs")
        if cg.decode_graphic(recovered, *dimensions) != cg.decode_graphic(intact, *dimensions):
            raise ValueError("Recovered original pixels or palette differ")
        already = len(current) >= len(proposed) and current[:len(proposed)] == proposed
        if len(current) > len(base) and not already:
            raise ValueError("A different decoder extension is already active")
        if not already:
            cg.resource_streams()[entry["magic"]] = proposed
            cg.graphic_data.cache_clear()
        reports.append(dict(magic=entry["magic"], length=len(proposed), sha256=entry["sha256"],
                            already_applied=already, proof=entry["proof"]))
    return reports
