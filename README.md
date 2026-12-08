# Daily Cycle Count Mobile App (Flutter + Google Sheets)

Aplikasi mobile **Daily Cycle Count** berbasis **Flutter (Android & iOS)** yang terhubung dua arah dengan **Google Sheets** melalui **Google Apps Script (Web App)**.

## Fitur Utama
- **Daftar Tugas Harian & Filter Lokasi**: Tarik master item dari tab `Master_Items` di Google Sheets, lengkap dengan filter Zona/Rak, status (`Semua`, `Belum Dihitung`, `Sudah Dihitung`, `Ada Selisih`), pencarian SKU/Barcode/Nama, serta progress bar harian.
- **Scan Barcode / QR Code**: Menggunakan kamera HP (`mobile_scanner`) lengkap dengan tombol Flash, Switch Kamera, dan fallback input SKU/Barcode manual.
- **Hitung Selisih (Variance) Otomatis**: Menghitung `Physical Qty - System Qty` secara real-time (`MATCH`, `SURPLUS`, `SHORTAGE`), lengkap dengan pilihan alasan selisih, catatan, dan nama operator.
- **Mode Offline & Auto-Sync**: Setiap hasil hitungan disimpan di penyimpanan lokal (`SharedPreferences`) terlebih dahulu. Jika sinyal gudang lemah/offline, data masuk antrean (`Pending Sync`) dan otomatis dikirim ke Google Sheets saat internet kembali (plus idempoten berdasarkan `Sync ID` sehingga tidak terjadi baris ganda saat retry).

---

## Struktur Proyek
```text
daily_cycle_count_app/
├── google_apps_script/
│   └── Code.gs                     # Backend Google Apps Script (Web App + Auto-setup template sheet)
├── lib/
│   ├── main.dart                   # Entry point & Material 3 theme
│   ├── models/
│   │   ├── app_settings.dart       # Konfigurasi URL Web App, API Key, nama operator
│   │   ├── count_record.dart       # Model hasil hitungan, variance, status, alasan selisih
│   │   └── cycle_item.dart         # Model master item & lokasi rak
│   ├── screens/
│   │   ├── count_entry_screen.dart # Form input fisik + kalkulator variance otomatis
│   │   ├── cycle_tasks_screen.dart # Dashboard harian + daftar item + filter zona/status
│   │   ├── home_shell.dart         # Navigasi utama (Tugas, Riwayat & Sync, Settings)
│   │   ├── scanner_screen.dart     # Kamera barcode/QR scanner + input manual
│   │   ├── settings_screen.dart    # Pengaturan URL GSheet, Tes Koneksi, Tarik Data
│   │   └── sync_queue_screen.dart  # Antrean sync offline & riwayat hitungan
│   ├── services/
│   │   ├── google_sheets_service.dart # HTTP client + handler redirect 302 Google Apps Script
│   │   └── local_storage_service.dart # Cache master item & antrean offline
│   ├── state/
│   │   └── cycle_count_controller.dart # State & konektivitas (auto-sync saat online)
│   └── utils/
│       └── number_format.dart
├── test/
│   └── cycle_count_test.dart
├── analysis_options.yaml
└── pubspec.yaml
```

---

## Langkah 1: Setup Google Sheets & Apps Script
1. Buat Google Sheets baru di Google Drive Anda (misalnya beri nama `Daily Cycle Count`).
2. Buka menu **Extensions > Apps Script**.
3. Hapus kode default, lalu salin seluruh isi file `google_apps_script/Code.gs` ke editor Apps Script.
4. Simpan proyek (Ctrl+S / Cmd+S).
5. Di toolbar atas Apps Script, pilih fungsi **`setupTemplateSheets`**, lalu klik **Run** (sekali saja) dan berikan izin akses ke Spreadsheet Anda.
   - Ini otomatis membuat 2 sheet: **`Master_Items`** (berisi header + 6 contoh item) dan **`Cycle_Count_Logs`**.
6. Klik **Deploy > New deployment**:
   - Select type: **Web app**
   - Execute as: **Me**
   - Who has access: **Anyone**
7. Klik **Deploy**, lalu salin **Web App URL** (`https://script.google.com/macros/s/.../exec`).

> **Tips Keamanan (Opsional):** Jika ingin membatasi akses, isi konstanta `API_SECRET` di `Code.gs`, deploy ulang (New version), lalu masukkan nilai yang sama di kolom **API Key / Secret** pada menu Settings aplikasi.

---

## Langkah 2: Setup Proyek Flutter di Perangkat Anda
Karena proyek ini berisi source code inti (`lib/`, `pubspec.yaml`, `test/`), jalankan perintah berikut di dalam folder `daily_cycle_count_app` untuk men-generate file platform `android/` dan `ios/`:

```bash
cd /Users/mac/.gemini/antigravity/scratch/daily_cycle_count_app
flutter create --platforms=android,ios .
flutter pub get
```

### Izin Kamera & Internet (Wajib untuk Barcode Scanner & Sync)

1. **Android** — buka `android/app/src/main/AndroidManifest.xml`, pastikan ada izin berikut di dalam `<manifest>` (di atas `<application>`):
   ```xml
   <uses-permission android:name="android.permission.INTERNET" />
   <uses-permission android:name="android.permission.CAMERA" />
   ```
   Dan pastikan `minSdk` di `android/app/build.gradle` (atau `build.gradle.kts`) minimal `21` (atau `23` sesuai kebutuhan `mobile_scanner`).

2. **iOS** — buka `ios/Runner/Info.plist`, tambahkan key berikut di dalam `<dict>`:
   ```xml
   <key>NSCameraUsageDescription</key>
   <string>Kamera digunakan untuk memindai barcode atau QR code barang saat cycle count.</string>
   ```

---

## Langkah 3: Jalankan Aplikasi & Pengujian
```bash
flutter test
flutter run
```

Untuk build APK Android:
```bash
flutter build apk --release
```

---

## Alternatif Instan: Mobile Web App / PWA (`web_app/`)
Jika belum memasang Flutter/Xcode/Android Studio, tersedia versi **Mobile Web App / PWA** di folder `web_app/` yang terhubung ke `Code.gs` yang sama:
- `web_app/index.html`, `web_app/styles.css`, `web_app/app.js`, `web_app/manifest.webmanifest`, `web_app/sw.js`, `web_app/icon.svg`

### Menjalankan Secara Lokal di Mac
```bash
ruby -run -ehttpd /Users/mac/.gemini/antigravity/scratch/daily_cycle_count_app/web_app -p8080
```
Lalu buka `http://localhost:8080` di browser.

> **Catatan Kamera & HP:** Browser HP mewajibkan **HTTPS** untuk akses kamera (`BarcodeDetector` / `getUserMedia`). Untuk dipakai dari HP Android/iOS, host folder `web_app/` ke layanan HTTPS gratis (misalnya Cloudflare Pages, Netlify, GitHub Pages, atau tunnel HTTPS) lalu pilih **Add to Home Screen**.

---

## Cara Pakai Singkat di Aplikasi
1. Buka tab **Settings**, tempel **Web App URL** dari Apps Script, isi **Nama Operator**, lalu klik **Tes Koneksi** dan **Tarik Master Item dari Google Sheets**.
2. Di tab **Tugas**, pilih Zona atau tekan tombol **Scan** untuk memindai barcode barang (atau tap langsung item di daftar).
3. Masukkan **Jumlah Fisik**. Jika ada selisih dari `System Qty`, pilih **Alasan Selisih** dan tambahkan catatan bila perlu, lalu klik **Simpan**.
4. Jika sedang online, hasil langsung masuk ke tab `Cycle_Count_Logs` dan memperbarui ringkasan terakhir di `Master_Items`. Jika offline, data masuk ke tab **Riwayat & Sync** dan akan dikirim otomatis saat sinyal kembali.
