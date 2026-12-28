#!/usr/bin/env python3
"""Import right-facing transparent PNGs. Optional Masks/<id>.png uses white for paint."""
from collections import Counter
from pathlib import Path
import colorsys
import json
import re
import struct
import zlib

try:
    from PIL import Image
except ImportError:
    Image = None

ROOT = Path(__file__).resolve().parent
OUT = ROOT / 'SharedAssets/VehicleAssets.xcassets'
W, H = 88, 40
PNG = b'\x89PNG\r\n\x1a\n'


def paeth(a, b, c):
    p = a + b - c
    return min((a, b, c), key=lambda v: abs(v - p))


def decode(blob):
    """PNG decoder for grayscale, indexed, RGB, GA and RGBA, including Adam7."""
    if not blob.startswith(PNG):
        raise ValueError('Not a PNG')
    pos = len(PNG)
    packed = bytearray()
    palette = transparency = b''
    while pos < len(blob):
        length, kind = struct.unpack_from('>I4s', blob, pos)
        data = blob[pos+8:pos+8+length]
        if struct.unpack_from('>I', blob, pos+8+length)[0] != zlib.crc32(kind + data):
            raise ValueError('Invalid PNG checksum')
        pos += 12 + length
        if kind == b'IHDR':
            w, h, depth, mode, _, _, interlace = struct.unpack('>IIBBBBB', data)
        elif kind == b'PLTE':
            palette = data
        elif kind == b'tRNS':
            transparency = data
        elif kind == b'IDAT':
            packed.extend(data)
        elif kind == b'IEND':
            break
    channels = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[mode]
    step = (channels * depth + 7) // 8
    maximum = (1 << depth) - 1
    key = None
    if transparency and mode in (0, 2):
        key = struct.unpack('>' + 'H' * channels, transparency)
    raw = zlib.decompress(packed)
    pos = 0
    pixels = [None] * (w * h)
    passes = [(0,0,8,8), (4,0,8,8), (0,4,4,8), (2,0,4,4),
              (0,2,2,4), (1,0,2,2), (0,1,1,2)] if interlace else [(0,0,1,1)]
    for x0, y0, dx, dy in passes:
        xs = range(x0, w, dx)
        if not xs:
            continue
        size = (len(xs) * channels * depth + 7) // 8
        prev = bytearray(size)
        for y in range(y0, h, dy):
            op = raw[pos]
            row = bytearray(raw[pos+1:pos+1+size])
            pos += size + 1
            for i in range(size):
                a = row[i-step] if i >= step else 0
                b = prev[i]
                c = prev[i-step] if i >= step else 0
                delta = (0, a, b, (a+b)//2, paeth(a,b,c))[op]
                row[i] = (row[i] + delta) & 255
            prev = row
            if depth == 16:
                values = struct.unpack('>' + 'H' * (size//2), row)
            elif depth == 8:
                values = row
            else:
                values = [(byte >> shift) & maximum for byte in row
                          for shift in range(8-depth, -1, -depth)]
            for j, x in enumerate(xs):
                samples = tuple(values[j*channels:(j+1)*channels])
                if mode == 3:
                    k = samples[0]
                    rgb = tuple(palette[k*3:k*3+3])
                    alpha = transparency[k] if k < len(transparency) else 255
                else:
                    v = tuple(s * 255 // maximum for s in samples)
                    rgb = v[:1]*3 if mode in (0,4) else v[:3]
                    alpha = v[-1] if mode in (4,6) else (0 if samples == key else 255)
                pixels[y*w+x] = rgb + (alpha,)
    return w, h, pixels


def read(path):
    if Image:
        with Image.open(path) as image:
            w, h = image.size
            rgba = image.convert('RGBA')
            data = rgba.get_flattened_data() if hasattr(rgba, 'get_flattened_data') else rgba.getdata()
    else:
        w, h, data = decode(path.read_bytes())
    return [data[((2*y+1)*h//(2*H))*w + (2*x+1)*w//(2*W)]
            for y in range(H) for x in range(W)]


def encode(pixels):
    def chunk(name, body):
        return struct.pack('>I', len(body)) + name + body + struct.pack('>I', zlib.crc32(name+body))
    rows = b''.join(b'\0' + bytes(c for px in pixels[i:i+W] for c in px)
                    for i in range(0, W*H, W))
    return (PNG + chunk(b'IHDR', struct.pack('>IIBBBBB', W,H,8,6,0,0,0))
            + chunk(b'IDAT', zlib.compress(rows, 9)) + chunk(b'IEND', b''))


def split(pixels, mask=None):
    # Learn the dominant hue from the door and fender band. Keep neutral
    # glass, trim, lower wheel wells and contrasting lamps in the overlay.
    hsv = [colorsys.rgb_to_hsv(r/255, g/255, b/255) for r,g,b,a in pixels]
    band = [i for i, p in enumerate(pixels) if p[3] and 20 <= i%W < 68 and 21 <= i//W <= 29]
    votes = Counter(round(hsv[i][0]*24)%24 for i in band if hsv[i][1] > .23 and hsv[i][2] > .11)
    hue, count = votes.most_common(1)[0] if votes else (0,0)
    colorful = count > len(band) * .12
    selected = []
    for i, (h,s,v) in enumerate(hsv):
        x, y = i%W, i//W
        if mask is not None:
            body = mask[i][0] >= 128 and mask[i][3] >= 128
        else:
            diff = abs(h - hue/24)
            wheel = y >= 27 and (9 <= x <= 26 or 61 <= x <= 78)
            lamp = (x < 7 or x > 80) and 19 <= y <= 30 and (s > .5 or v > .85)
            if colorful:
                body = min(diff, 1-diff) < .088 and s > .15 and v > .09
            else:
                body = s < .29 and v > .11 and (y >= 21 or y <= 14 or x < 18 or x > 69)
            body = body and not wheel and not lamp and y < 35
        if body and pixels[i][3]:
            selected.append(i)
    shades = sorted(hsv[i][2] for i in selected)
    peak = max(.01, shades[int(.94*len(shades))]) if shades else 1
    paint = [(0,0,0,0)] * len(pixels)
    detail = pixels[:]
    for i in selected:
        gray = min(255, round(55 + 200*hsv[i][2]/peak))
        paint[i] = (gray, gray, gray, pixels[i][3])
        detail[i] = (0,0,0,0)
    if not selected:
        print('Warning: no body detected. Supply a white-on-black mask for precise paint.')
    return paint, detail


def write(name, pixels):
    folder = OUT / (name + '.imageset')
    folder.mkdir(parents=True, exist_ok=True)
    filename = name + '.png'
    (folder / filename).write_bytes(encode(pixels))
    meta = {'images': [{'idiom': 'universal', 'filename': filename}],
            'info': {'author': 'xcode', 'version': 1},
            'properties': {'template-rendering-intent': 'original'}}
    (folder / 'Contents.json').write_text(json.dumps(meta, indent=2) + '\n')


if __name__ == '__main__':
    for path in sorted((ROOT / 'NewSprites').glob('*.png')):
        name = path.stem.lower()
        if not re.fullmatch('[a-z0-9]+', name):
            raise SystemExit('Use a catalog ID as filename: ' + path.name)
        original = read(path)
        mask = path.parent / 'Masks' / path.name
        paint, detail = split(original, read(mask) if mask.exists() else None)
        write(name, original)
        write(name + '_paint', paint)
        write(name + '_detail', detail)
        print('Imported', name)
