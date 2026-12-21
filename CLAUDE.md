# VOLTGEN ring app

Flutter app (iOS + Android) for the VOLTGEN R1 smart ring, Japan market.

## Rules
- Import widgets from `package:material_ui/material_ui.dart`, not `flutter/material.dart` (deprecated).
- The design is the spec: build every screen exactly as `design/baseline` (mochi, 2026-12-20: pixel for pixel). The only change from the prototype: the device is 「リング」, never 「指輪」. Female screens (F*) follow the prototype too (plum, friendly tone).
- Colours, text styles, radii and spacing come from `lib/theme/design_tokens.g.dart` (generated from the prototype by `tool/design/extract_tokens.py`; never edit it). Do not add literal values in screens. Motion comes from `lib/theme/tokens.dart`.
- A rebuilt screen is added to `test/pixel/screens.dart` and set to `gated` in `design/coverage.json`; it merges only when `flutter test test/pixel` passes its threshold. See `design/README.md`.
- Screens depend on `RingDevice` (`lib/ring/ring_device.dart`) only, never on the vendor SDK directly. Use `MockRingDevice` in tests.
- Copy is the prototype's copy, word for word (except 指輪 → リング). Health values are reference values: use 目安 / 推定値 / 参考値, never diagnosis words (検知, 異常, 診断, 改善, 治療, 不眠).
- Peer items share one card style and one height. Every row of a list has the same trailing elements.
- Every page root uses `VPage` (`lib/ui/widgets/v_page.dart`): it paints the page colour full height and resets Material's letter spacing to 0.
- Tab root pages use the date as the title (15px, w700, as the prototype). No big page titles.
- Minimal text. Do not add explanatory paragraphs.
- Before pushing: `flutter analyze` must report no issues and `flutter test` must pass. Add a widget test for each new screen.
- Work on a `claude/<topic>` branch and open a PR against `main`. Do not push to `main` directly.

## Layout
- `lib/theme/` tokens, `lib/ring/` models and device interface, `lib/ui/` pixel-matched views and widgets (data in, callbacks out), `lib/app/` router, shell, adapters (real data → view data) and non-design pages, `lib/setup/` sign-in and pairing flow, `lib/store/` local storage, `lib/data/` derived values.
