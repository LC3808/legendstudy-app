"""Offline review only. Coordinates refer to the unmodified scan. No network or publication."""
from hashlib import sha256
from pathlib import Path
import cv2 as cv
import numpy as np
from paper_batch import red_dropout, propose_margins

MODEL = 'e396488615dff875476934b2d43c94ecc1d1545ad608e67be79bf8ef9d0b0087'


def load_model(path):
    import onnxruntime as ort
    ort.disable_telemetry_events()
    data = Path(path).read_bytes()
    if sha256(data).hexdigest() != MODEL:
        raise ValueError('Unexpected segmentation weights')
    opts = ort.SessionOptions()
    opts.intra_op_num_threads = 4
    return ort.InferenceSession(data, opts, providers=['CPUExecutionProvider'])


def probabilities(scan, session):
    rgb = cv.resize(scan, (1152, 1536), interpolation=cv.INTER_AREA)[:, :, ::-1]
    tensor = (rgb.astype('float32') / 255 - .5).transpose(2, 0, 1)[None]
    logits = session.run(['logits'], {'input': tensor})[0][0]
    p = np.exp(logits - logits.max(0))
    p /= p.sum(0)
    return np.uint8(255 * p[1:].transpose(1, 2, 0))


def flatten_map(shape, rows):
    """Interpolate measured baseline slopes separately on the two sides of the fold."""
    h, w = shape[:2]
    y = np.arange(h, dtype='float32')
    x = np.arange(w, dtype='float32')
    delta = np.zeros((h, w), 'float32')
    for side in (0, 1):
        samples = []
        for row in rows:
            if len(row) != 5 or int(row[0][0] >= w/2) != side:
                continue
            a = np.asarray(row, dtype=float)
            if a[-1, 0] < a[2, 0]:
                a = a[:3]
            slope, intercept = np.polyfit(*a.T, 1)
            if abs(slope) < .05 and np.max(abs(a[:, 1]-a[:, 0]*slope-intercept)) < h*.003:
                samples.append((a[:, 1].mean(), slope))
        if samples:
            drift = np.interp(y, *zip(*sorted(samples)))
            offset = (x - w*(.25+.5*side))
            taper = np.clip((x-w/2)*(2*side-1)/(.035*w), 0, 1)
            delta += drift[:, None] * (offset*taper)
    delta *= np.clip(np.minimum(y, h-1-y)[:, None]/(.08*h), 0, 1)
    return np.broadcast_to(x, delta.shape).copy(), y[:, None]+delta


def enhance(a):
    return cv.addWeighted(a, 1.65, cv.GaussianBlur(a, (0, 0), 1.65), -.65, 0)


def segment(scan, scores, page, transform):
    gray = red_dropout(scan)
    h, w = gray.shape
    base = propose_margins(gray, page['items'], transform)
    printed, handwriting, overlap = cv.split(cv.resize(scores, (w, h)))
    ink = cv.add(handwriting, overlap)
    raw = gray.copy()
    raw[ink > 153] = 255
    erase = (ink > 141) & (printed < 94) & (overlap < 100)
    mask = cv.dilate(erase.astype('uint8'), np.ones((3, 3), np.uint8))
    mask[printed > 100] = 0
    for row in page['rows']:
        for center in row:
            cv.circle(mask, tuple(center), round(w*.008), 0, -1)
    # Rescue broad connected axes/curves above choices, never synthesize pixels.
    binary = cv.morphologyEx(np.uint8(base < 210), cv.MORPH_CLOSE, np.ones((7, 7), np.uint8))
    _, regions, stats, _ = cv.connectedComponentsWithStats(binary)
    boxes = []
    for idx, (x, y, dx, dy, area) in enumerate(stats[1:], 1):
        if not (.20*w < dx < .46*w and .06*h < dy < .32*h):
            continue
        if not any(abs(r[0][0]-x) < .16*w and max(t[1] for t in r) > y+dy for r in page['rows']):
            continue
        part = np.s_[y:y+dy, x:x+dx]
        if np.mean(binary[part]) > .12:
            continue
        keep = cv.dilate(np.uint8(regions[part] == idx), np.ones((5, 5), np.uint8))
        mask[part][keep > 0] = 0
        boxes.append([int(v) for v in (x, y, dx, dy)])
    base[mask > 0] = 255
    return raw, base, boxes


def marker_samples(gray, rows):
    """Only the repeated circled ordinals, never the answer values."""
    for row in rows:
        if len(row) != 5:
            continue
        for j, (x, y) in enumerate(row):
            crop = gray[y-29:y+29, x-29:x+29]
            if crop.shape == (58, 58):
                yield j, (x, y), crop


def reference_markers(samples):
    yy, xx = np.ogrid[-29:29, -29:29]
    outer = xx*xx+yy*yy > 24**2
    refs = {}
    for j in range(5):
        valid = [(key, a) for key, k, a in samples if k == j and (a[outer] < 202).sum() < 8]
        if len(valid) < 3:
            continue
        median = np.median([a for _, a in valid], axis=0)
        refs[j] = min(valid, key=lambda pair: np.mean(abs(pair[1]-median)))
    return refs


def normalize_markers(base, gray, rows, refs):
    changes = []
    for j, (x, y), crop in marker_samples(gray, rows):
        if j not in refs:
            continue
        key, ref = refs[j]
        scores = cv.matchTemplate(crop, ref[6:-6, 6:-6], cv.TM_CCOEFF_NORMED)
        score = float(scores.max())
        if score < .45:
            continue
        base[y-29:y+29, x-29:x+29] = ref
        changes.append(dict(x=x, y=y, ordinal=j+1, reference=key, match=round(score, 3)))
    return changes


def tiled_scores(a, session):
    if a.shape != (4032, 3024, 3):
        raise ValueError('Expected photo_scan output')
    b = np.zeros((2304, 1728, 3), np.uint8)
    for y in (0, 1):
        for x in (0, 1):
            z = a[1848*y:1848*y+2184, 1386*x:1386*x+1638]
            p = cv.resize(probabilities(z, session), (936, 1248))
            b[y*1152:y*1152+1152, x*864:x*864+864] = p[y*96:y*96+1152, x*72:x*72+864]
    return b


def review_page(scan, page, transform, session, refs):
    scores = probabilities(scan, session)
    fusion = cv.addWeighted(cv.resize(scores, (1728, 2304)), .55,
                            tiled_scores(scan, session), .45, 0)
    _, result, boxes = segment(scan, fusion, page, transform)
    log = normalize_markers(result, red_dropout(scan), page['rows'], refs)
    maps = flatten_map(scan.shape, page['rows'])
    def adjust(im):
        return enhance(cv.remap(im, *maps, cv.INTER_CUBIC, borderMode=cv.BORDER_REPLICATE))
    return adjust(scan), adjust(result), dict(markers=log, boxes=boxes, review_required=True)
