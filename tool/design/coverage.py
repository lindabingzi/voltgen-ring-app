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
rows, counts = [], {}
for name, e in cov.items():
    r = rep.get(name, {})
    diff = r.get('diff')
    ok = e['status'] == 'gated' and diff is not None and diff <= e.get('threshold', 0.03)
    counts[e['status']] = counts.get(e['status'], 0) + 1
    done = ok and e.get('data') == 'real' and e.get('device')
    rows.append('| %s | %s | %s | %s | %s | %s | %s | %s |' % (
        name, e['title'], '女' if e['gender'] == 'female' else '共通/男', LABEL[e['status']],
        '—' if diff is None else '%.1f%%' % (diff * 100),
        '%.0f%%' % (e.get('threshold', 0.03) * 100),
        {'fixture': '假数据', 'real': '真数据'}.get(e.get('data'), e.get('data')),
        '✓' if e.get('device') else '—') + (' ✅' if done else ''))

head = [
    '# 覆盖矩阵 (自动生成，勿手改)',
    '',
    '每个设计画面一行。完成 = 重建済 且差异 ≤ 阈值 + 真数据 + 真机验证 (✅)。',
    '生成: `flutter test test/pixel && python3 tool/design/coverage.py`；状态在 `design/coverage.json` 改。',
    '',
    '合计 %d 画面: %s' % (len(cov), '、'.join('%s %d' % (LABEL[k], v) for k, v in sorted(counts.items()))),
    '',
    '| 画面 | 标题 | 版本 | 状态 | 差异 | 阈值 | 数据 | 真机 |',
    '| --- | --- | --- | --- | --- | --- | --- | --- |',
]
(ROOT / 'design/coverage.md').write_text('\n'.join(head + rows) + '\n')
print('\n'.join(head[5:6]))
