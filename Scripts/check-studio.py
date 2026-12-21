"""Compare Kept's compiled studio colors with the design guide in sRGB."""
from pathlib import Path
import json
import re

ROOT = Path(__file__).resolve().parents[1]
SWIFT = ROOT / 'Packages/KeptCore/Sources/KeptCore/Design'


def luminance(hex_color):
    def component(value):
        v = value / 255
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    rgb = bytes.fromhex(hex_color[1:])
    return sum(component(v) * weight for v, weight in zip(rgb, (0.2126, 0.7152, 0.0722)))


def contrast(a, b):
    low, high = sorted([luminance(a), luminance(b)])
    return (high + 0.05) / (low + 0.05)


def main():
    colors = (SWIFT / 'AppPalette.swift').read_text()
    foregrounds = (SWIFT / 'Theme.swift').read_text()
    roles = re.findall(r'\b(?:paper|ink|sage)\d*\b', colors.split('static func color')[0])
    themes = json.loads((ROOT / 'docs/design/Elsepin-Themes.json').read_text())['themes']
    if len(roles) != 14 or len({t['kept'] for t in themes}) != 9:
        raise ValueError('Review the studio role or theme list')
    ratios = []
    for theme in themes:
        name = theme['kept']
        pair = re.search(rf'case \.{name}: hex = dark \? 0x(\w+) : 0x(\w+)', foregrounds)
        for mode, flag, index in [('dark', 'true', 1), ('light', 'false', 2)]:
            section = colors.split(f'case (.{name}, {flag}):')[1].split(']')[0]
            entries = re.findall(r'0x([0-9a-fA-F]{6})', section)
            reference = theme['kept' + mode.title()]
            if entries != [reference[r][1:] for r in roles]:
                raise ValueError(f'{name} {mode} colors differ from the reference')
            if not pair or pair[index] != theme[mode]['onAccent'][1:]:
                raise ValueError(f'{name} {mode} action text differs from the reference')
            pairs = [(reference[text], reference[surface])
                     for text in ('ink900', 'ink500', 'sage') for surface in ('paper50', 'paper100')]
            pairs.append((reference['sage'], theme[mode]['onAccent']))
            for a, b in pairs:
                ratio = contrast(a, b)
                if ratio < 4.5:
                    raise ValueError(f'{name} {mode} {a} on {b} contrast {ratio:.2f}')
                ratios.append(ratio)
    print(f'{len(themes)*2*len(roles)} colors, {len(ratios)} contrast pairs, minimum {min(ratios):.2f} to 1')


if __name__ == '__main__':
    main()
