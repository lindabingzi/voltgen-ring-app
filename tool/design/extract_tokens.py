#!/usr/bin/env python3
"""Extract design values from the frozen prototype HTML.

    python3 tool/design/extract_tokens.py

Reads design/baseline/screens/*.dc.html (only the app screens listed in
design/reference/index.json), collects every colour, text style, radius and
spacing value used in inline styles and SVG attributes, and writes:

  design/tokens.json                 values, usage counts and where they appear
  lib/theme/design_tokens.g.dart     the same values as Dart constants

Screens must use these constants instead of literal values. Do not edit the
generated Dart file by hand; change the prototype and run this again.
"""
import json
import subprocess
import re
from collections import Counter, defaultdict
from html.parser import HTMLParser
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SCREENS = ROOT / 'design/baseline/screens'
INDEX = ROOT / 'design/reference/index.json'
OUT_JSON = ROOT / 'design/tokens.json'
OUT_DART = ROOT / 'lib/theme/design_tokens.g.dart'
LINES = ROOT / 'design/line_heights.json'  # Chromium's line-height: normal per size

HEX = re.compile(r'#([0-9a-fA-F]{8}|[0-9a-fA-F]{6}|[0-9a-fA-F]{3})\b')
RGBA = re.compile(r'rgba?\(\s*([\d.]+)\s*,\s*([\d.]+)\s*,\s*([\d.]+)\s*(?:,\s*([\d.]+)\s*)?\)')
PX = re.compile(r'(-?[\d.]+)px')
COLOR_PROPS = ('color', 'background', 'background-color', 'border', 'border-color', 'border-top',
               'border-bottom', 'border-left', 'border-right', 'fill', 'stroke', 'box-shadow', 'outline')


def norm_hex(h):
    h = h.upper()
    if len(h) == 3:
        h = ''.join(c * 2 for c in h)
    if len(h) == 6:
        h = 'FF' + h
    else:  # RRGGBBAA -> AARRGGBB
        h = h[6:] + h[:6]
    return h


def rgba_hex(m):
    r, g, b = (int(float(x)) for x in m.group(1, 2, 3))
    a = float(m.group(4)) if m.group(4) is not None else 1.0
    return '%02X%02X%02X%02X' % (round(a * 255), r, g, b)


def colors_in(value):
    out = [norm_hex(m.group(1)) for m in HEX.finditer(value)]
    out += [rgba_hex(m) for m in RGBA.finditer(value)]
    return out


def parse_style(s):
    decl = {}
    for part in s.split(';'):
        if ':' in part:
            k, v = part.split(':', 1)
            decl[k.strip().lower()] = v.strip()  # later declarations win
    return decl


class Collector(HTMLParser):
    def __init__(self, screen, acc):
        super().__init__()
        self.screen, self.acc = screen, acc
        self.font = [{}]  # inherited font context

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        st = parse_style(a.get('style') or '')
        for attr in ('fill', 'stroke', 'stop-color', 'color'):
            if a.get(attr):
                for c in colors_in(a[attr]):
                    self.acc['color'][c].add(self.screen)
        for k, v in st.items():
            if k in COLOR_PROPS or k.startswith('background'):
                for c in colors_in(v):
                    self.acc['color'][c].add(self.screen)
                if 'gradient(' in v:
                    self.acc['gradient'][re.sub(r'\s+', ' ', v)].add(self.screen)
            if k == 'border-radius':
                for px in PX.findall(v):
                    self.acc['radius'][float(px)].add(self.screen)
            if k in ('padding', 'margin', 'gap', 'row-gap', 'column-gap', 'padding-top', 'padding-bottom',
                     'padding-left', 'padding-right', 'margin-top', 'margin-bottom'):
                for px in PX.findall(v):
                    if float(px) > 0:
                        self.acc['space'][float(px)].add(self.screen)
        ctx = dict(self.font[-1])
        for k in ('font-size', 'line-height', 'font-weight', 'letter-spacing'):
            if k in st:
                ctx[k] = st[k]
        if 'font-size' in st:
            size = PX.search(st['font-size'])
            if size:
                lh = PX.search(ctx.get('line-height', '') or '')
                ls = PX.search(ctx.get('letter-spacing', '') or '')
                w = ctx.get('font-weight', '400')
                w = {'normal': '400', 'bold': '700'}.get(w, w)
                key = (float(size.group(1)), int(w) if w.isdigit() else 400,
                       float(lh.group(1)) if lh else None, float(ls.group(1)) if ls else 0.0)
                self.acc['text'][key].add(self.screen)
        if tag not in ('br', 'img', 'input', 'meta', 'link', 'path', 'circle', 'rect', 'line', 'stop', 'use'):
            self.font.append(ctx)

    def handle_endtag(self, tag):
        if len(self.font) > 1:
            self.font.pop()


def num(v):
    return ('%g' % v).replace('.', '_')


def main():
    screens = json.loads(INDEX.read_text())
    themes = {'shared': defaultdict(lambda: defaultdict(set)), 'female': defaultdict(lambda: defaultdict(set))}
    for s in screens:
        acc = themes[s['gender']]
        Collector(s['name'], acc).feed((SCREENS / s['file']).read_text())

    out = {}
    for theme, acc in themes.items():
        out[theme] = {
            'color': sorted(({'argb': k, 'uses': len(v), 'screens': sorted(v)} for k, v in acc['color'].items()),
                            key=lambda x: -x['uses']),
            'gradient': sorted(({'css': k, 'uses': len(v), 'screens': sorted(v)} for k, v in acc['gradient'].items()),
                               key=lambda x: -x['uses']),
            'text': sorted(({'size': k[0], 'weight': k[1], 'lineHeight': k[2], 'letterSpacing': k[3],
                             'uses': len(v), 'screens': sorted(v)} for k, v in acc['text'].items()),
                           key=lambda x: (-x['uses'], x['size'])),
            'radius': sorted(({'px': k, 'uses': len(v)} for k, v in acc['radius'].items()), key=lambda x: x['px']),
            'space': sorted(({'px': k, 'uses': len(v)} for k, v in acc['space'].items()), key=lambda x: x['px']),
        }
    OUT_JSON.write_text(json.dumps(out, ensure_ascii=False, indent=1) + '\n')

    normal = json.loads(LINES.read_text()) if LINES.exists() else {}
    L = ['// GENERATED by tool/design/extract_tokens.py from design/baseline. Do not edit.',
         '// Every value used by the prototype screens. Screens use these, never literals.',
         '// ignore_for_file: constant_identifier_names', '',
         "import 'package:material_ui/material_ui.dart';", '']
    for theme, cls in (('shared', 'D'), ('female', 'DF')):
        t = out[theme]
        L.append('/// Colours of the %s screens (c + ARGB).' % ('shared / male' if theme == 'shared' else 'female (F*)'))
        L.append('abstract final class %sColors {' % cls)
        for c in t['color']:
            L.append('  /// %d screens' % c['uses'])
            L.append('  static const c%s = Color(0x%s);' % (c['argb'], c['argb']))
        L.append('}')
        L.append('')
        L.append('/// Text styles: s{size}w{weight}[h{line height}][l{letter spacing}]. Without h, the height is CSS line-height: normal.')
        L.append('abstract final class %sText {' % cls)
        seen = set()
        for x in t['text']:
            name = 's%sw%d' % (num(x['size']), x['weight'])
            if x['lineHeight']:
                name += 'h' + num(x['lineHeight'])
            if x['letterSpacing']:
                name += 'l' + num(x['letterSpacing']).replace('-', 'm')
            if name in seen:
                continue
            seen.add(name)
            args = ['fontSize: %g' % x['size'], 'fontWeight: FontWeight.w%d' % (round(x['weight'] / 100) * 100),
                    # Variable fonts (the reference NotoSansJP) need the axis set explicitly.
                    'fontVariations: [FontVariation.weight(%d)]' % x['weight']]
            lh = x['lineHeight'] or normal.get('%g' % x['size'])
            if lh:
                args.append('height: %g / %g' % (lh, x['size']))
                args.append('leadingDistribution: TextLeadingDistribution.even')
            if x['letterSpacing']:
                args.append('letterSpacing: %g' % x['letterSpacing'])
            L.append('  /// %d screens' % x['uses'])
            L.append('  static const %s = TextStyle(%s);' % (name, ', '.join(args)))
        L.append('}')
        L.append('')
    sh = out['shared']
    L.append('/// Corner radii used anywhere in the prototype.')
    L.append('abstract final class DRadius {')
    for r in sorted({x['px'] for th in out.values() for x in th['radius']}):
        L.append('  static const r%s = %s;' % (num(r), float(r)))
    L.append('}')
    L.append('')
    L.append('/// Paddings, margins and gaps used anywhere in the prototype.')
    L.append('abstract final class DSpace {')
    for r in sorted({x['px'] for th in out.values() for x in th['space']}):
        L.append('  static const s%s = %s;' % (num(r), float(r)))
    L.append('}')
    OUT_DART.write_text('\n'.join(L) + '\n')
    try:
        subprocess.run(['dart', 'format', str(OUT_DART)], check=False, capture_output=True)
    except FileNotFoundError:
        print('dart not on PATH: run dart format on', OUT_DART)
    for th, t in out.items():
        print(th, {k: len(v) for k, v in t.items()})


if __name__ == '__main__':
    main()
