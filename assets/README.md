# assets/

- `icon.png` — composite Notifyloop logo source used for the standard Android launcher icon.
- `icon_background.png` and `icon_foreground.png` — gradient background and transparent mark
  used for Android adaptive launcher icons.
- `screenshots/` — app screenshots used in `README.md`, changelog entries and store listings.
  Name them in display order, e.g. `01-dashboard.png`, `02-list.png`, `03-form.png`.

The in-app logo is drawn in `Source-Code/lib/core/widgets/notifyloop_logo.dart`. If the Flutter
app needs additional bundled images, place them in `Source-Code/assets/` and register them in
`Source-Code/pubspec.yaml` under `flutter: assets:`.
