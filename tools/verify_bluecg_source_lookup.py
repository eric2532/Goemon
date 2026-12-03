"""Pin the original client's duplicate sprite-ID selection contract from its bytes."""
import hashlib
import json
from pathlib import Path
import struct

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT.parent / 'Magic Power'
OUT = ROOT / 'build/Other Files/Asset Toolkit/Blue Cross Gate Pets'


def executable_image(path):
    raw = path.read_bytes()
    pe = struct.unpack_from('<I', raw, 0x3c)[0]
    count = struct.unpack_from('<H', raw, pe + 6)[0]
    optional_size = struct.unpack_from('<H', raw, pe + 20)[0]
    optional = pe + 24
    base = struct.unpack_from('<I', raw, optional + 28)[0]
    image = bytearray(struct.unpack_from('<I', raw, optional + 56)[0])
    for n in range(count):
        at = optional + optional_size + n * 40
        _, rva, size, offset = struct.unpack_from('<IIII', raw, at + 8)
        image[rva:rva + size] = raw[offset:offset + size]
    return raw, bytes(image), base


def main():
    from capstone import Cs, CS_ARCH_X86, CS_MODE_32
    memory_path = SOURCE / 'research/newclient20261030/combat/bluecg-virtual-memory.bin'
    exe_path = SOURCE / 'research/newclient20261030/source/bluecg.exe'
    memory = memory_path.read_bytes()
    exe, image, base = executable_image(exe_path)
    decoder = Cs(CS_ARCH_X86, CS_MODE_32)
    earlier_path = SOURCE / 'research/crossgate/bluecg-game-virtual-memory.bin'
    earlier = earlier_path.read_bytes()
    ranges = [(0x454a09, 0x454abd), (0x454ad5, 0x454af8),
              (0x454c03, 0x454cb1), (0x454550, 0x45457f)]
    sections = []
    for begin, end in ranges:
        snapshot = memory[begin - base:end - base]
        historical = earlier[begin - base:end - base]
        sections.append(dict(start=hex(begin), end=hex(end),
            sha256=hashlib.sha256(snapshot).hexdigest(),
            instructions=[dict(address=hex(i.address), bytes=i.bytes.hex(),
                               instruction=i.mnemonic + ' ' + i.op_str)
                          for i in decoder.disasm(snapshot, begin)],
            earlier_snapshot_sha256=hashlib.sha256(historical).hexdigest(),
            earlier_instructions=[dict(address=hex(i.address), bytes=i.bytes.hex(),
                                       instruction=i.mnemonic + ' ' + i.op_str)
                                  for i in decoder.disasm(historical, begin)]))
    for captured in (memory, earlier):
        block = captured[0x454a37-base:0x454abd-base]
        decoded = [(i.mnemonic, i.op_str) for i in decoder.disasm(block, 0x454a37)]
        assert ('cmp', 'edx, -1') in decoded and ('je', '0x454a61') in decoded
        assert ('mov', 'edx, eax') in decoded and ('inc', 'eax') in decoded
        assert ('mov', 'dword ptr [edi], edx') in decoded
        assert ('mov', 'word ptr [esp + eax + 0x7000c], bx') in decoded or any(
            mnemonic == 'mov' and operand.endswith(', bx') and 'esp + eax' in operand
            for mnemonic, operand in decoded)
    names = []
    for n in range(9):
        at = 0x547b24 + n * 0x80 - base
        name = memory[at:at + 128].split(b'\0')[0].decode('ascii')
        names.append(name)
    report = dict(
        executable=str(exe_path.resolve()), executable_sha256=hashlib.sha256(exe).hexdigest(),
        memory_snapshot=str(memory_path.resolve()), memory_snapshot_sha256=hashlib.sha256(memory).hexdigest(),
        earlier_memory_snapshot=str(earlier_path.resolve()), earlier_memory_snapshot_sha256=hashlib.sha256(earlier).hexdigest(),
        proof='Disassembled client memory bytes, not comments in a recovery tool. Both archived snapshots independently contain the duplicate-ID slot reuse and unconditional overwrite logic. The NewClient snapshot has instrumentation and enlarged archive buffers; its cited instructions and the earlier instructions are both recorded. The on-disk executable is packed, so these unpacked code bytes cannot be compared directly to its PE sections.',
        contract=[
            'Index rows are read sequentially in the archive loop (fread of 12 bytes at 0x454a09–0x454a22).',
            'The sprite ID minus 100000 indexes an initially -1 slot map (0x454a37–0x454a61). An existing slot is reused; only a previously unseen ID increments the row count.',
            'Offset, animation count, high-color flag and archive number are unconditionally written into that slot (0x454a68–0x454ab5). Thus later rows for the same ID replace earlier rows.',
            'The archive counter increments and advances the index path by 256 bytes (0x454ad5–0x454af2). The nine built-in AnimeInfo filename strings are in the recorded native order.',
            'The final unique table is copied into 36-byte entries, then sorted by ID (0x454c03–0x454cac). Runtime loading indexes this table (0x454550).',
        ],
        archive_order=names,
        scope='This proves which layout the inspected client can select by an ID. It does not prove earlier drawings are identical, establish tameability, or turn a different old layout into a separate pet form. External image evidence may still identify an old layout and is retained separately.',
        sections=sections)
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / 'source-native-id-selection-proof.json').write_text(json.dumps(report, indent=2) + '\n')
    print(json.dumps(dict(executable_sha256=report['executable_sha256'], ranges_verified=len(sections), archive_order=names)))


if __name__ == '__main__':
    main()
