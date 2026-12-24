import os
from pathlib import Path
import struct
import zlib


def chunk(key, data):
    return struct.pack(">I", len(data)) + key + data + struct.pack(">I", zlib.crc32(key + data))


for width, height in [(1080, 12000), (6000, 4000), (1200, 30000), (8192, 6144)]:
    header = struct.pack(">2I5B", width, height, 8, 6, 0, 0, 0)
    stream = zlib.compressobj(2)
    data = bytearray()
    top = bytes([255, 0, 0, 255]) * (width // 2) + bytes([0, 255, 0, 128]) * (width // 2)
    bottom = bytes([0, 0, 255, 255]) * (width // 2) + bytes([255, 255, 255, 96]) * (width // 2)
    for y in range(height):
        line = top if y < height // 2 else bottom
        data.extend(stream.compress(b"\0" + line))
    data.extend(stream.flush())
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", data) + chunk(b"IEND", b"")
    print(width, height, len(png))
    assert width * height // 256 <= len(png) <= 32 << 20
    (Path(os.environ["FIXTURES"]) / f"{width}x{height}.png").write_bytes(png)
