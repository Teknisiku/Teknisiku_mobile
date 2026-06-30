# 📱 TeknisiKu - Mobile Application

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter">
  <img src="https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart">
  <img src="https://img.shields.io/badge/Supabase-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white" alt="Supabase">
  <img src="https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black" alt="Firebase">
  <img src="https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android">
</p>

## 📖 Tentang Proyek

**TeknisiKu Mobile** adalah aplikasi layanan _on-demand_ berbasis seluler yang dibangun menggunakan **Flutter**. Aplikasi ini menghubungkan pelanggan (User) yang membutuhkan jasa servis perangkat dengan Teknisi profesional serta Pemilik Toko (Owner). 

Aplikasi ini beroperasi dalam ekosistem terpadu bersama **TeknisiKu Web Admin Dashboard** dan menggunakan **Supabase** sebagai _Backend-as-a-Service_ (BaaS).

---

## ✨ Fitur Utama Mobile

- 👤 **Multi-Role User**: Mendukung peran `User` (Pelanggan), `Teknisi`, dan `Owner` (Pemilik Toko).
- 📍 **Lokasi & Peta**: Integrasi _Google Maps_ / _Flutter Map_ untuk melacak lokasi toko dan teknisi.
- 📱 **QR Code Scanner**: Fitur pemindaian QR untuk verifikasi perangkat atau transaksi yang cepat.
- 🔔 **Push Notifications**: Terintegrasi dengan _Firebase Cloud Messaging (FCM)_ untuk notifikasi _real-time_.
- 📷 **Upload Media**: Unggah foto masalah perangkat atau bukti pembayaran secara langsung.
- 🔐 **Autentikasi**: Login dan Register aman terhubung dengan sistem Auth Supabase.

---

## 📋 Prasyarat Sistem (Environment Setup)

Untuk memastikan aplikasi berjalan dengan performa maksimal (menggunakan **Impeller Engine**) dan stabil selama fase _development_, pastikan *environment* berikut telah terpenuhi:

| Komponen | Versi Minimum | Keterangan |
| :--- | :--- | :--- |
| **Flutter SDK** | `3.38.1` (Stable) | Framework utama dengan dukungan rendering Impeller. |
| **Dart SDK** | `3.x` (Bundled) | Terbundel bersama Flutter SDK. |
| **JDK** | `17.0.12` | Java Development Kit (LTS) untuk _build_ sistem Android. |
| **Gradle** | `8.13` | _Build automation tool_ (versi wajib untuk SDK 35). |
| **Android SDK** | `35` | Target *platform* Android terbaru. |

### Ekstensi VS Code (Rekomendasi)
- **Flutter** & **Dart** (Official extensions by Dart-Code).
- **Error Lens** (Membantu _debugging_ dan melihat error langsung di _inline code_).

---

## 🚀 Panduan Instalasi (Getting Started)

### 1. Clone Repository & Setup Folder
```bash
git clone https://github.com/Riko/TeknisiKu.git
cd TeknisiKu/TeknisiKu-mobile/Teknisiku_mobile
```

### 2. Install Dependencies
Jalankan perintah berikut untuk mengunduh semua *packages* yang dibutuhkan:
```bash
flutter pub get
```

### 3. Konfigurasi Environment (`.env`)
Aplikasi membutuhkan konfigurasi API Keys agar terhubung dengan backend Supabase dan layanan eksternal lainnya.
1. Buat file `.env` di _root folder_ proyek mobile (`Teknisiku_mobile/.env`).
2. Masukkan konfigurasi berikut sesuai dengan kredensial proyek (sesuaikan dengan nilai asli):
   ```env
   SUPABASE_URL=https://[YOUR_PROJECT_REF].supabase.co
   SUPABASE_ANON_KEY=[YOUR_ANON_KEY]
   GOOGLE_MAPS_API_KEY=[YOUR_MAPS_API_KEY]
   ```

### 4. Konfigurasi Gradle (Khusus Android)
Sebelum menjalankan aplikasi di emulator atau perangkat nyata, pastikan konfigurasi Gradle sudah sesuai:
Buka `android/gradle/wrapper/gradle-wrapper.properties` dan pastikan nilainya:
```properties
distributionUrl=https\://services.gradle.org/distributions/gradle-8.13-all.zip
```

---

## 🏗️ Menjalankan Program (Run App)

### Menggunakan CLI / Terminal:
Untuk menjalankan aplikasi di mode _debug_:
```bash
flutter run
```

Jika Anda ingin mencoba melakukan kompilasi dalam format APK untuk di-_deploy_ ke _smartphone_:
```bash
flutter build apk --release
```
_File APK akan tersimpan di dalam folder `build/app/outputs/flutter-apk/app-release.apk`._

---

## 📁 Struktur Folder Utama
```text
Teknisiku_mobile/
├── android/          # 🤖 Konfigurasi native Android (Gradle, Manifest)
├── ios/              # 🍏 Konfigurasi native iOS
├── lib/              # 🎯 Sumber utama logika aplikasi Dart/Flutter
│   ├── pages/        # 📄 Folder screens/UI (dibagi per role: user, nonuser)
│   ├── service/      # 🌐 Logika komunikasi API (Supabase/Gateway)
│   ├── utils/        # 🛠️ Helper functions (FileHelper, Validator, dll)
│   └── main.dart     # 🚀 Entry point aplikasi
├── assets/           # 🖼️ Gambar statis, icon, dan font
├── .env              # ⚙️ Konfigurasi Environment (Jangan di-commit!)
└── pubspec.yaml      # 📦 Daftar dependensi Flutter (packages, versi, dll)
```

---

## 🆘 Troubleshooting

- **Error pada Android Build (Gradle Exception):** 
  Buka folder proyek Android Anda di Android Studio untuk melakukan sinkronisasi Gradle otomatis, atau bersihkan _cache_ dengan menjalankan:
  ```bash
  flutter clean
  flutter pub get
  ```
- **Masalah Peta (Map Blank/Abu-abu):** 
  Pastikan `GOOGLE_MAPS_API_KEY` di file `.env` dan di dalam file `android/app/src/main/AndroidManifest.xml` valid dan *Billing* di Google Cloud Console aktif.
- **Supabase Unauthorized / Exception:**
  Pastikan Token/Key di `.env` sudah tepat dan RLS (Row Level Security) di Supabase diizinkan untuk _Anon Key_ pada tabel publik.