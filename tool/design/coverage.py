#!/usr/bin/env python3
"""Write design/coverage.md: every design screen, its status and score.

    flutter test test/pixel && python3 tool/design/coverage.py

Inputs: design/coverage.json (status per screen, edited by hand when a screen
is rebuilt or wired to real data / checked on a device) and
build/pixel/report.json (scores from the last pixel test run).
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
cov = json.loads((ROOT / 'design/coverage.json').read_text())
rep_file = ROOT / 'build/pixel/report.json'
rep = json.loads(rep_file.read_text()) if rep_file.exists() else {}

LABEL = {'todo': '未着手', 'baseline': '旧画面', 'gated': '重建済'}
rows, counts, failing = [], {}, 0
for name, e in cov.items():
    r = rep.get(name, {})
    diff = r.get('diff')
    # Pixel gate (test/pixel/harness.dart): share of differing pixels, colour
    # of flat areas, largest single differing region. `fail` lists what failed.
    ok = e['status'] == 'gated' and diff is not None and not r.get('fail')
    failing += e['status'] == 'gated' and diff is not None and not ok
    counts[e['status']] = counts.get(e['status'], 0) + 1
    done = ok and e.get('data') == 'real' and e.get('device')
    reg = r.get('region') or {}
    rows.append('| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |' % (
        name, e['title'], '女' if e['gender'] == 'female' else '共通/男', LABEL[e['status']],
        '—' if diff is None else '%.1f%%' % (diff * 100),
        '%.0f%%' % (e.get('threshold', 0.03) * 100),
        '—' if diff is None else '%d' % r.get('colourTiles', 0),
        '—' if diff is None else '%.0f px² (%d,%d %d×%d)' % (
            reg.get('area', 0), reg.get('x', 0), reg.get('y', 0), reg.get('w', 0), reg.get('h', 0)),
        '—' if diff is None else ('✓' if ok else '✗'),
        {'fixture': '假数据', 'real': '真数据'}.get(e.get('data'), e.get('data')),
        '✓' if e.get('device') else '—') + (' ✅' if done else ''))

head = [
    '# 覆盖矩阵 (自动生成，勿手改)',
    '',
    '每个设计画面一行。完成 = 重建済 且像素门槛通过 + 真数据 + 真机验证 (✅)。',
    '像素门槛 (3 倍屏，详 `design/README.md`): 差异 ≤ 阈值、色块 = 颜色不对的平坦 16px 块 (须 0)、'
    '最大区域 = 最大一块差异的面积 (须 ≤ 100 px²) 和位置。',
    '生成: `flutter test test/pixel && python3 tool/design/coverage.py`；状态在 `design/coverage.json` 改。',
    '',
    '合计 %d 画面: %s；像素门槛不通过 %d' % (
        len(cov), '、'.join('%s %d' % (LABEL[k], v) for k, v in sorted(counts.items())), failing),
    '',
    '| 画面 | 标题 | 版本 | 状态 | 差异 | 阈值 | 色块 | 最大区域 | 门槛 | 数据 | 真机 |',
    '| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |',
]
(ROOT / 'design/coverage.md').write_text('\n'.join(head + rows) + '\n')
print('\n'.join(head[5:6]))
