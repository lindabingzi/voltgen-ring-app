# VOLTGEN ring app

Flutter app (iOS + Android) for the VOLTGEN R1 smart ring.

- `lib/theme/tokens.dart`: design tokens from the approved prototype
- `lib/ring/`: domain models and `RingDevice`, the only door to the ring.
  `MockRingDevice` serves fixture data until the native bridge to the
  QC Wireless SDK lands.
- `lib/ui/`: the design's screens (views and data classes, checked
  pixel by pixel in `test/pixel`)
- `lib/app/`: router, tab shell and the adapters that build each view's
  data from the ring and the stores; `lib/setup/`: first-run setup

Run `flutter test` before pushing.
