# VOLTGEN ring app

Flutter app (iOS + Android) for the VOLTGEN R1 smart ring, Japan market.

## Rules
- Import widgets from `package:material_ui/material_ui.dart`, not `flutter/material.dart` (deprecated).
- Colours, radii and motion come from `lib/theme/tokens.dart`. Base is black, white and grey; colour is only for data types (sleep indigo, heart red, activity orange, SpO2 cyan). Do not add hex values in screens.
- Screens depend on `RingDevice` (`lib/ring/ring_device.dart`) only, never on the vendor SDK directly. Use `MockRingDevice` in tests.
- Copy is Japanese, short sentences, です・ます. Device is 「リング」. Health values are reference values: use 目安 / 推定値 / 参考値, never diagnosis words (検知, 異常, 診断).
- Peer items share one card style and one height. Every row of a list has the same trailing elements.
- Tab root pages use the date as the title (15px, w600). No big page titles.
- Minimal text. Do not add explanatory paragraphs.
- Before pushing: `flutter analyze` must report no issues and `flutter test` must pass. Add a widget test for each new screen.
- Work on a `claude/<topic>` branch and open a PR against `main`. Do not push to `main` directly.

## Layout
- `lib/theme/` tokens, `lib/ring/` models and device interface, `lib/screens/` pages, `lib/widgets/` shared widgets.
