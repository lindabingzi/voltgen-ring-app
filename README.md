# VOLTGEN ring app

Flutter app (iOS + Android) for the VOLTGEN R1 smart ring.

- `lib/theme/tokens.dart`: design tokens from the approved prototype
- `lib/ring/`: domain models and `RingDevice`, the only door to the ring.
  `MockRingDevice` serves fixture data until the native bridge to the
  QC Wireless SDK lands.
- `lib/screens/`, `lib/widgets/`: UI

Run `flutter test` before pushing.
