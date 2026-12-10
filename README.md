# POS Warung Android (Offline SQLite)

Aplikasi kasir POS Android berbasis Flutter + Drift (SQLite) dengan pemindai barcode kamera (`mobile_scanner`) dan pencetakan struk Bluetooth (`flutter_bluetooth_serial`).

## Cara Build APK di GitHub Actions
1. Ekstrak seluruh isi file ZIP ini dan upload ke repositori GitHub Anda (pertahankan struktur folder `lib/`, `android/`, `.github/`, dan `pubspec.yaml`).
2. Masuk ke tab **Actions** pada repositori GitHub dan jalankan workflow **Build Flutter APK**.
3. Setelah selesai, unduh file APK pada bagian **Artifacts** (`pos-warung-release-apk`).
