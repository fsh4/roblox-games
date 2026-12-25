"""python slim.py <place.rbxl>: empties the collision data of every MeshPart (no mesh in the game collides)"""
import hashlib
import struct
import sys

EMPTY = hashlib.md5(b"").digest()


def unpack(raw, size):
    out, p = bytearray(), 0
    while p < len(raw):
        token = raw[p]
        p += 1
        count = token >> 4
        if count == 15:
            while True:
                more = raw[p]
                p += 1
                count += more
                if more != 255:
                    break
        out += raw[p:p + count]
        p += count
        if p >= len(raw):
            break
        back = raw[p] | raw[p + 1] << 8
        p += 2
        count = (token & 15) + 4
        if token & 15 == 15:
            while True:
                more = raw[p]
                p += 1
                count += more
                if more != 255:
                    break
        start = len(out) - back
        if back >= count:
            out += out[start:start + count]
        else:
            for i in range(count):
                out.append(out[start + i])
    assert len(out) == size
    return bytes(out)


def pack(name, data):
    return name + struct.pack("<III", 0, len(data), 0) + data


def main(path):
    d = open(path, "rb").read()
    out, p, names, hits, others = [d[:32]], 32, {}, 0, []
    while p < len(d):
        name = d[p:p + 4]
        small, size, _ = struct.unpack("<III", d[p + 4:p + 16])
        end = p + 16 + (small or size)
        raw = d[p + 16:end]
        piece = d[p:end]
        if name == b"SSTR":
            piece = pack(name, struct.pack("<II", 0, 1) + EMPTY + struct.pack("<I", 0))
        elif name in (b"INST", b"PROP"):
            data = unpack(raw, size) if small else raw
            kind, length = struct.unpack("<II", data[:8])
            word = data[8:8 + length].decode()
            if name == b"INST":
                names[kind] = word
            elif data[8 + length] == 28:
                if names[kind] != "MeshPart" or word not in ("PhysicalConfigData", "AeroMeshData"):
                    others.append(names[kind] + "." + word)
                hits += (len(data) - 9 - length) // 4
                piece = pack(name, data[:9 + length] + bytes(len(data) - 9 - length))
        out.append(piece)
        p = end
    assert not others, "shared strings used elsewhere: " + ", ".join(others)
    done = b"".join(out)
    open(path, "wb").write(done)
    print("slim: %d meshes, %.1f MB -> %.1f MB" % (hits, len(d) / 1e6, len(done) / 1e6))


if __name__ == "__main__":
    main(sys.argv[1])
