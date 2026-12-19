# Validate QUST VMAD (version 5, object format 2) in hand-built handler ESPs.
# VMAD wstrings are uint16 length + bytes with NO trailing NUL. A length that counts a NUL
# shifts every field after it: the engine then reads a garbage property name and can
# fail-fast (0xC0000409) while formatting the "property cannot be initialized" warning.
#
# Usage: python check_handler_vmad.py <plugin.esp> [...]   (exit 1 on any malformed VMAD)
import struct
import sys
import zlib
from pathlib import Path


class VmadError(Exception):
    pass


class _R:
    def __init__(self, b: bytes):
        self.b, self.i = b, 0

    def take(self, n: int) -> bytes:
        if self.i + n > len(self.b):
            raise VmadError(f"read past end at {self.i} (+{n}, size {len(self.b)})")
        v = self.b[self.i : self.i + n]
        self.i += n
        return v

    def u8(self) -> int:
        return self.take(1)[0]

    def u16(self) -> int:
        return struct.unpack("<H", self.take(2))[0]

    def u32(self) -> int:
        return struct.unpack("<I", self.take(4))[0]

    def name(self, what: str, allow_empty: bool = False) -> str:
        at = self.i
        raw = self.take(self.u16())
        if not raw and allow_empty:
            return ""
        if not raw or any(c < 0x20 or c > 0x7E for c in raw):
            raise VmadError(f"bad {what} at {at}: {raw!r}")
        return raw.decode("ascii")


def _value(r: _R, typ: int) -> None:
    if typ == 1:
        r.take(8)
    elif typ == 2:
        r.name("string value", allow_empty=True)
    elif typ in (3, 4):
        r.take(4)
    elif typ == 5:
        r.take(1)
    elif typ in (11, 13, 14, 15):
        n = r.u32()
        r.take(n * {11: 8, 13: 4, 14: 4, 15: 1}[typ])
    elif typ == 12:
        for _ in range(r.u32()):
            r.name("string array item", allow_empty=True)
    else:
        raise VmadError(f"unknown property type {typ} at {r.i - 2}")


def _scripts(r: _R, out: list) -> None:
    for _ in range(r.u16()):
        script = r.name("script name")
        status = r.u8()
        if status > 3:
            raise VmadError(f"script {script}: status {status}")
        props = []
        for _ in range(r.u16()):
            pname = r.name(f"property name in {script}")
            typ, pstatus = r.u8(), r.u8()
            if pstatus not in (1, 3):
                raise VmadError(f"{script}.{pname}: status {pstatus}")
            _value(r, typ)
            props.append(pname)
        out.append((script, props))


def verify_vmad(vmad: bytes) -> list:
    """Parse a QUST VMAD; return [(script, [props])] incl. alias scripts. Raise VmadError if malformed."""
    r = _R(vmad)
    ver, fmt = r.u16(), r.u16()
    if ver != 5 or fmt != 2:
        raise VmadError(f"version {ver} / object format {fmt} (want 5 / 2)")
    out: list = []
    _scripts(r, out)
    if r.i == len(vmad):
        return out
    # Quest fragments
    if r.u8() != 2:
        raise VmadError("fragment version != 2")
    nfrag = r.u16()
    r.name("fragment file", allow_empty=True)
    for _ in range(nfrag):
        r.take(2 + 2 + 4 + 1)
        r.name("fragment script")
        r.name("fragment name")
    # Aliases
    for _ in range(r.u16()):
        r.take(8)  # object (format 2)
        aver, afmt = r.u16(), r.u16()
        if aver != 5 or afmt != 2:
            raise VmadError(f"alias VMAD version {aver} / format {afmt}")
        _scripts(r, out)
    if r.i != len(vmad):
        raise VmadError(f"{len(vmad) - r.i} trailing bytes")
    return out


def _records(b: bytes, i: int, end: int):
    while i < end:
        sig = b[i : i + 4]
        size = struct.unpack_from("<I", b, i + 4)[0]
        if sig == b"GRUP":
            yield from _records(b, i + 24, i + size)
            i += size
        else:
            yield sig, struct.unpack_from("<I", b, i + 8)[0], struct.unpack_from("<I", b, i + 12)[0], b[i + 24 : i + 24 + size]
            i += 24 + size


def check_plugin(path: Path) -> list:
    b = path.read_bytes()
    found = []
    for sig, flags, fid, data in _records(b, 0, len(b)):
        if sig != b"QUST" or not data:
            continue
        if flags & 0x40000:
            data = zlib.decompress(data[4:])
        j = 0
        while j < len(data):
            typ = data[j : j + 4]
            n = struct.unpack_from("<H", data, j + 4)[0]
            if typ == b"VMAD":
                try:
                    found.append((fid, verify_vmad(data[j + 6 : j + 6 + n])))
                except VmadError as e:
                    raise VmadError(f"{path.name} QUST {fid:08X}: {e}") from None
            j += 6 + n
    return found


def main(argv: list) -> int:
    bad = 0
    for p in argv:
        try:
            for fid, scripts in check_plugin(Path(p)):
                print(f"OK {Path(p).name} QUST {fid:08X}: " + "; ".join(f"{s}({','.join(pr)})" for s, pr in scripts))
        except VmadError as e:
            print("MALFORMED", e)
            bad += 1
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
