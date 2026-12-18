# QR Converter (Flutter Web MVP)

Create QR codes from text, URLs, Wi-Fi, contacts, email, phone and SMS, and read QR codes from images.

## Setup
1. `flutter create qr_converter --platforms web`
2. Copy `lib/`, `pubspec.yaml` and `.github/` from this zip over the new project.
3. `flutter pub get && flutter run -d chrome`

## Deploy (GitHub Pages)
1. Push to a GitHub repo's `main` branch.
2. Repo Settings > Pages > Source: **GitHub Actions**.
3. Each push builds and deploys to `https://<user>.github.io/<repo>/`.

## Notes
- A single QR holds ~2,900 characters.
- `AdSlot` in `lib/main.dart` is the placeholder for phase 2 ads.
