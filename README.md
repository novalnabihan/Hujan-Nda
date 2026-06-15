# ☔ HujanNda

**Aplikasi cuaca berbasis komunitas — oleh rakyat, untuk rakyat.**

HujanNda lahir dari keresahan sederhana: setiap mau berangkat ke kampus, saya selalu bertanya ke teman *"gimana cuaca di sana?"* — dan selalu dijawab telat. Dari situ muncul ide: bagaimana kalau siapapun bisa langsung report kondisi cuaca di tempatnya, dan orang lain yang butuh info bisa langsung lihat di peta secara real-time?

Jadi ya, ini pada dasarnya adalah **crowdsourced weather app**. User bisa melaporkan kondisi cuaca di lokasi mereka (cerah, berawan, gerimis, hujan, hujan lebat), dan laporan itu muncul sebagai marker di peta interaktif. Untuk daerah yang belum ada user report-nya, app ini juga pakai **OpenWeatherMap API** sebagai fallback supaya peta tidak kosong.

---

## ✨ Fitur Utama

| Fitur | Deskripsi |
|---|---|
| 🗺️ **Peta Interaktif** | Lihat laporan cuaca dari user lain di sekitarmu dalam bentuk marker di peta |
| 📝 **Submit Laporan** | Laporkan kondisi cuaca di lokasimu saat ini (5 kategori: cerah → hujan lebat) |
| 🔄 **Real-time Updates** | Peta terupdate secara real-time lewat Firestore stream |
| 🌐 **Fallback API** | Daerah tanpa laporan user tetap tampilkan cuaca dari OpenWeatherMap |
| 🏅 **Badge Kontributor** | Dapatkan badge berdasarkan kontribusimu (Kontributor Baru, Aktif, Konsisten, Lokal Makassar) |
| 📊 **Profil & Statistik** | Lihat total laporan, consistency rate, dominant area, dan riwayat laporanmu |
| ⏱️ **Cooldown System** | Rate limit 30 menit antar laporan untuk mencegah spam |
| 🕐 **Auto-Expire** | Laporan otomatis expired setelah 60 menit, dibersihkan oleh Cloud Function |
| 🔍 **Search** | Cari lokasi di peta lewat search bar |
| 📋 **Cluster Detail** | Tap cluster marker untuk lihat detail semua laporan di area tersebut |
| 🧭 **Onboarding** | Panduan interaktif saat pertama kali masuk app |
| 🔐 **Google Sign-In** | Autentikasi mudah pakai akun Google |

---

## 🛠️ Tech Stack

| Kategori | Teknologi |
|---|---|
| **Framework** | Flutter (Dart) |
| **Backend** | Firebase (Firestore, Auth, Cloud Functions) |
| **Autentikasi** | Firebase Auth + Google Sign-In |
| **Database** | Cloud Firestore |
| **Peta** | flutter_map + OpenStreetMap tiles |
| **Geolocation** | Geolocator + Geocoding |
| **Geo Query** | GeoFlutterFire Plus (query berbasis radius) |
| **Weather API** | OpenWeatherMap API (fallback) |
| **Scheduled Jobs** | Firebase Cloud Functions (Node.js) |
| **State Management** | StatefulWidget + StreamBuilder |
| **Environment** | flutter_dotenv (.env) |
| **Clustering** | flutter_map_marker_cluster |

---

## 📁 Struktur Folder & Penjelasan File

```
hujan_nda/
├── lib/                          # Source code utama Flutter
│   ├── main.dart                 # Entry point app, setup Firebase, routing awal
│   ├── firebase_options.dart     # Konfigurasi Firebase (auto-generated)
│   │
│   ├── models/                   # Data models
│   │   ├── report.dart           # Model laporan cuaca + enum WeatherCondition
│   │   ├── fallback_weather.dart # Model data cuaca dari OpenWeatherMap
│   │   ├── weather_maker.dart    # Custom Marker yang menyimpan data Report
│   │   └── contributor_badge.dart # Model badge kontributor (tipe, label, emoji)
│   │
│   ├── screens/                  # Halaman-halaman utama app
│   │   ├── home_screen.dart      # Halaman utama: peta + submit laporan + marker
│   │   ├── login_screen.dart     # Halaman login (Google Sign-In)
│   │   ├── onboarding_screen.dart # Panduan pertama kali untuk user baru
│   │   ├── profile_screen.dart   # Halaman profil + statistik user
│   │   └── public_contributor_screen.dart # Halaman profil kontributor publik
│   │
│   ├── services/                 # Business logic & interaksi backend
│   │   ├── auth_service.dart     # Handle Google Sign-In + auto-create user profile
│   │   ├── report_service.dart   # Submit laporan, rate limit, consistency check, dominant area
│   │   ├── map_service.dart      # Ambil laporan nearby via Firestore (stream & one-shot)
│   │   ├── weather_fallback_service.dart # Fetch cuaca dari OpenWeatherMap + caching 15 menit
│   │   ├── cooldown_service.dart # Cek & format sisa cooldown antar laporan
│   │   └── debug_seed_service.dart # [Debug] Generate dummy data untuk testing
│   │
│   ├── utils/                    # Helper functions
│   │   ├── weather_condition_helper.dart  # Hitung mayoritas cuaca + warna marker/cluster
│   │   ├── report_freshness_helper.dart   # Status freshness laporan (Fresh/Normal/Basi)
│   │   ├── contributor_badge_helper.dart  # Evaluasi badge berdasarkan aktivitas user
│   │   └── profile_display_helper.dart    # Format tanggal gabung + badge label
│   │
│   └── widgets/                  # Reusable UI components
│       ├── home_top_bar.dart     # Top bar di home screen (summary cuaca + greeting)
│       ├── home_search_bar.dart  # Search bar untuk cari lokasi di peta
│       ├── cooldown_banner.dart  # Banner countdown sisa waktu cooldown
│       ├── cluster_detail_sheet.dart     # Bottom sheet detail saat tap cluster
│       ├── report_detail_sheet.dart      # Bottom sheet detail saat tap single marker
│       ├── fallback_weather_marker.dart  # Marker khusus untuk data dari OpenWeatherMap
│       ├── profile_header_card.dart      # Card header di halaman profil
│       ├── profile_stats_grid.dart       # Grid statistik di halaman profil
│       ├── profile_recent_reports.dart   # List laporan terbaru di profil
│       └── profile_action_section.dart   # Tombol aksi di halaman profil (logout, dll)
│
├── functions/                    # Firebase Cloud Functions (Node.js)
│   ├── index.js                  # Scheduled function: hapus laporan expired tiap 60 menit
│   └── package.json              # Dependencies Cloud Functions
│
├── assets/                       # Aset statis
│   └── AppLogo.png               # Logo aplikasi
│
├── android/                      # Konfigurasi native Android
├── ios/                          # Konfigurasi native iOS
├── web/                          # Konfigurasi web
├── windows/                      # Konfigurasi Windows
├── linux/                        # Konfigurasi Linux
├── macos/                        # Konfigurasi macOS
│
├── .env                          # API key OpenWeatherMap (JANGAN di-commit!)
├── .firebaserc                   # Firebase project alias
├── firebase.json                 # Konfigurasi Firebase (functions, hosting, dll)
├── pubspec.yaml                  # Dependencies & konfigurasi Flutter
├── pubspec.lock                  # Lock file dependencies
├── analysis_options.yaml         # Lint rules
└── .gitignore                    # File yang diabaikan Git
```

---

## 🔄 Alur Kerja Aplikasi

```
User buka app
    │
    ├── Belum login? ──→ Login Screen (Google Sign-In)
    │
    ├── Pertama kali? ──→ Onboarding Screen
    │
    └── Home Screen
         │
         ├── Peta menampilkan marker laporan cuaca dari user lain (real-time)
         │
         ├── Kalau tidak ada laporan user di area tertentu
         │   └── Fetch dari OpenWeatherMap API sebagai fallback
         │
         ├── User bisa submit laporan cuaca (dengan cooldown 30 menit)
         │   ├── Ambil lokasi GPS user
         │   ├── Simpan ke Firestore dengan geohash
         │   ├── Evaluasi konsistensi (bandingkan dengan laporan sekitar)
         │   └── Update statistik user
         │
         └── Cloud Function berjalan tiap 60 menit
             └── Hapus laporan yang sudah expired
```

---

## ⚙️ Cara Menjalankan

### Prasyarat

- Flutter SDK `^3.11.5`
- Firebase CLI
- Akun Firebase dengan project yang sudah dikonfigurasi
- API key [OpenWeatherMap](https://openweathermap.org/api)

### Setup

1. **Clone repository**
   ```bash
   git clone https://github.com/username/hujan_nda.git
   cd hujan_nda
   ```

2. **Buat file `.env` di root project**
   ```
   OPENWEATHER_API_KEY=api_key_kamu_di_sini
   ```

3. **Install dependencies Flutter**
   ```bash
   flutter pub get
   ```

4. **Setup Firebase**
   ```bash
   firebase login
   flutterfire configure
   ```

5. **Deploy Cloud Functions**
   ```bash
   cd functions
   npm install
   firebase deploy --only functions
   ```

6. **Run app**
   ```bash
   flutter run
   ```

---

## 📌 Catatan

- Laporan cuaca **auto-expire setelah 60 menit** dan dibersihkan oleh Cloud Function yang berjalan per jam.
- **Cooldown 30 menit** di production (30 detik di debug mode) antar laporan untuk mencegah spam.
- Fallback weather dari OpenWeatherMap di-**cache selama 15 menit** untuk menghemat kuota API.
- **Consistency check**: setiap laporan baru dibandingkan dengan laporan lain dalam radius 2km & 30 menit terakhir untuk mengevaluasi akurasi user.
- **Dominant area** dihitung ulang setiap kelipatan 10 laporan.
- Koordinat user di-**round ke 3 desimal** (~111 meter) untuk privasi.

---

<p align="center">
  Dibuat dengan ☕ dan keresahan oleh <a href="https://github.com/username">nopal</a>
</p>
