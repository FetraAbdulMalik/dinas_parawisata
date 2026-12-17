# SILOKA GARUT — Katalog Kebudayaan dan Warisan (Flutter + Supabase)

Dibuat dari desain Figma "ui-parawisata": Masuk, Daftar, Home, Peta Destinasi,
Favorit, Detail + Pemutar Audio, Profil, Pengaturan Privasi, dan FAQ. Antarmuka
aplikasi menggunakan bahasa Indonesia.

## Struktur repository dan alur distribusi

### Struktur repository

```text
guriang_garut/
├── assets/
│   ├── images/                 # Foto, logo, dan ikon aplikasi
│   └── stories/                # Cerita destinasi dalam format .txt
├── lib/
│   ├── db/                     # SQLite dan cache lokal
│   ├── models/                 # Model destinasi, budaya, berita, dan buku
│   ├── providers/              # State aplikasi
│   ├── screens/                # Halaman dan alur UI Flutter
│   ├── services/               # Integrasi Supabase dan layanan
│   ├── utils/                  # Utilitas bersama
│   └── widgets/                # Komponen UI bersama
├── supabase/
│   ├── config.toml
│   └── functions/              # Supabase Edge Functions
├── test/                       # Unit test dan widget test
├── tools/
│   └── build_website.ps1       # Build web dan salin APK ke paket web
├── web/                        # Entry point dan konfigurasi Flutter Web
├── android/                    # Proyek platform Android
├── ios/                        # Proyek platform iOS
├── linux/                      # Proyek platform Linux
├── macos/                      # Proyek platform macOS
├── windows/                    # Proyek platform Windows
├── database_manual.sql          # Referensi skema SQLite
├── pubspec.yaml                # Dependensi dan aset Flutter
└── README.md
```

### Alur pengujian dan distribusi

```mermaid
flowchart LR
    A["1. Pengujian suite<br/>flutter test"] --> B["2. Build Android<br/>flutter build apk --release"]
    B --> C["3. Build web + paket APK<br/>tools/build_website.ps1"]
    C --> D["4. Dokumentasi & rilis<br/>Publikasikan build/web"]
```

Build Android pada langkah 2 diperlukan lebih dulu karena script build website
menyalin APK yang sudah dibuat ke `build/web/downloads/guriang-garut.apk`.
Script menggunakan `.env` bila tersedia. Hasil website dipublikasikan dari
folder `build/web/`.

## Cara menjalankan

1. Pasang Flutter SDK (>= 3.19) dan Android Studio/SDK.
2. Di dalam folder proyek ini, buat folder platform (android, ios, dll):

       flutter create . --project-name guriang_garut --org com.example

   (Perintah ini tidak menimpa folder `lib/` dan `pubspec.yaml` yang sudah ada.
   Bila `pubspec.yaml` terganti, kembalikan dependensinya dari berkas ini.)
3. Ambil paket dan jalankan:

       flutter pub get
       flutter run --dart-define-from-file=.env

4. Buat APK:

       flutter build apk --release --dart-define-from-file=.env

   Hasil: `build/app/outputs/flutter-apk/app-release.apk`

## Aplikasi SILOKA GARUT di browser

Versi web menjalankan aplikasi Flutter yang sama dengan APK, termasuk katalog
kebudayaan dan navigasi. Browser menyimpan data lokalnya sendiri; akun dan
sinkronisasi Supabase memerlukan konfigurasi `.env`. Peta menampilkan relief
terrain dan bangunan 3D pada zoom dekat. Data bangunan berasal dari
OpenFreeMap/OpenStreetMap, sehingga detail objek bergantung pada ketersediaan
pemetaan di tiap lokasi. Setelah APK release dibuat, jalankan
script berikut dari PowerShell untuk membangun website dan menyalin APK ke
folder unduhannya:

       .\tools\build_website.ps1

Script ini juga memakai `.env` untuk mengaktifkan Supabase bila file tersedia.
Publikasikan seluruh isi `build/web`. Pengunjung akan langsung membuka aplikasi
web SILOKA GARUT di browser.

## Verifikasi email pendaftaran

Pendaftaran memerlukan Supabase Auth. Di Supabase Dashboard, aktifkan konfirmasi
email pada **Authentication → Providers → Email**. Untuk mengirim email kepada
pengguna secara andal, konfigurasi SMTP pada **Authentication → SMTP Settings**
dan pastikan URL situs/redirect yang digunakan aplikasi terdaftar di
**Authentication → URL Configuration**. Tanpa konfirmasi email aktif, Supabase
dapat langsung membuat sesi dan tidak mengirim email verifikasi; tanpa SMTP
khusus, pengiriman bawaan Supabase memiliki batasan.

## Database SQLite (lokal/offline)

File `guriang_garut.db` dibuat otomatis saat aplikasi pertama dibuka
(`lib/db/database_helper.dart`).

| Tabel          | Kolom utama                                                                 |
|----------------|-----------------------------------------------------------------------------|
| `users`        | id, name, email (unik), salt, password_hash (SHA-256 + salt), created_at, auth_uid |
| `destinations` | id, name, category, location, description, history, latitude, longitude, image_url, video_url |
| `favorites`    | user_id, destination_id (kunci gabungan, hapus berantai)                    |

### Melihat struktur database secara manual

Buka database kosong di DB Browser for SQLite, pilih tab **Execute SQL**, buka
file `database_manual.sql`, lalu jalankan dengan tombol **▶**. Script membuat
struktur tabel dan contoh destinasi beserta kategorinya untuk dipelajari.
Tabel `users` berisi cache profil akun aplikasi dan tidak menyimpan kredensial
Supabase. Untuk akun Supabase, nama disinkronkan ke metadata autentikasi dan
tabel `profiles`; foto profil disimpan di bucket `profile-avatars` dan dicache
di perangkat. Penghapusan akun melalui pengaturan privasi juga menghapus
profil, favorit, dan foto profil cloud. File SQL ini adalah salinan inspeksi
dan tidak menggantikan database aktif aplikasi yang tersimpan di perangkat.

Destinasi diisi otomatis (seed), termasuk contoh Warisan Budaya Tak Benda Garut
seperti Lais, Surak Ibra, dan Badeng. Untuk menambah atau mengubah data, edit
daftar `data` di `_seed` atau `_seedIntangibleHeritage` sesuai jenis datanya.
Versi database 6 menambahkan data budaya; versi 8 menambahkan cache UID Supabase
dan jalur fallback media; versi 15 menambahkan cache foto profil lokal pada
instalasi lama tanpa menghapus akun maupun daftar favorit; versi 18 menghapus
destinasi alam dan favorit terkait, versi 19 menambahkan cache katalog budaya,
versi 25 menghapus kembali kategori alam dari database lokal yang sudah lebih
baru dari versi 18, dan versi 26 membersihkan data alam saat aplikasi memuat
destinasi serta saat cache lokal disinkronkan.
Koordinat destinasi bersifat perkiraan; verifikasi sebelum digunakan untuk
navigasi.

### Pokok Kebudayaan & Warisan

Beranda menyediakan enam katalog: manuskrip dan naskah kuno; cagar budaya;
WBTB; bahasa, aksara, dan sastra; permainan dan olahraga tradisional; serta
pengetahuan dan teknologi tradisional. Detail tiap katalog memiliki kolom
khusus, termasuk transkripsi, klasifikasi, status penetapan, koordinat, dan
inventarisasi sesuai jenisnya. Data katalog disimpan di Supabase dan dicache
di perangkat untuk dibaca saat offline.

Tabel `destinations` dipakai untuk data budaya yang terhubung dengan peta,
favorit, dan ulasan; tabel tersebut tidak menerima destinasi alam. Koordinat
destinasi boleh kosong, tetapi Latitude dan Longitude harus diisi bersamaan
agar titik dapat ditampilkan di peta.
Entri awal katalog budaya mencakup enam modul dan sepuluh kategori OPK. Entri
awal diberi status
"Perlu verifikasi"; template inventarisasi bukan klaim bahwa suatu objek atau
koleksi telah dipastikan ada. Cocokkan setiap data dengan inventaris, komunitas,
dan dokumen resmi sebelum mengubah status menjadi "Terverifikasi". Aplikasi
mewajibkan referensi sumber sebelum status tersebut dapat dipilih.

Akun admin dapat menambah, mengubah, dan menghapus data dari setiap modul.
Foto dimasukkan sebagai URL gambar (satu tautan per baris). Supabase RLS
membatasi perubahan katalog kepada admin.

Untuk mengelola verifikasi destinasi budaya langsung dari form admin, buka
**Kelola destinasi → pilih destinasi → Edit destinasi**. Isi
**Sumber / referensi** (URL atau nomor dokumen resmi) sebelum memilih
**Terverifikasi**. Form menolak status terverifikasi tanpa sumber; SQL Supabase
juga menerapkan aturan yang sama. Status dan referensi tampil pada halaman
detail destinasi.

Favorit akun disinkronkan antarperangkat melalui Supabase. Favorit memerlukan
sesi masuk; akun lokal lama tetap menyimpan favorit hanya di perangkat.

Status lama destinasi tetap diterima untuk menjaga data yang sudah tersimpan.
Kategori lama juga tetap dapat dibaca dan disesuaikan saat destinasi lama diedit.
Kategori OPK seperti Manuskrip, Seni, dan Tradisi Lisan dipilih langsung dari
dropdown kategori. Klasifikasi objek cagar budaya muncul khusus untuk objek
diduga cagar budaya.

Admin dapat mengelola Berita & Event dengan judul, deskripsi, lokasi, tanggal,
gambar, koordinat, harga tiket, dan status publikasi melalui menu Profil →
Kelola berita & event.

Admin juga dapat menambah dan mengedit PDF maksimal 20 MB pada halaman Produk
Hukum, Buku Digital, dan Kajian. Buku digital dapat memakai sampul JPG, PNG,
atau WebP maksimal 5 MB. Audio MP3 dapat ditambahkan pada editor destinasi dan
berita/event.


## Cerita destinasi dari Word

Cerita dapat dikelola sebagai file teks terpisah, tanpa menempelkan teks panjang
ke kode:

1. Buka dokumen di Microsoft Word, pilih **Save As**, lalu pilih format
   **Plain Text (.txt)**.
2. Jika diminta memilih encoding, pilih **UTF-8**.
3. Simpan file ke `assets/stories/` dengan nama destinasi huruf kecil dan spasi
   diganti garis bawah. Contoh:

       Candi Cangkuang                 -> assets/stories/candi_cangkuang.txt
       Lais                            -> assets/stories/lais.txt

4. Jalankan aplikasi. Saat database dibuat atau diperbarui, aplikasi menyalin
   file cerita yang cocok ke kolom `history` destinasi. Cerita tersimpan di
   database dan muncul di halaman detail serta digunakan untuk suara otomatis.
   Jika file `.txt` belum tersedia, cerita `history` yang sudah ada tetap
   digunakan.

Folder `assets/stories/` sudah terdaftar di `pubspec.yaml`. Untuk mengubah
cerita setelah aplikasi pernah dijalankan, naikkan versi database di
`lib/db/database_helper.dart` dan tambahkan sinkronisasi migrasi untuk versi
tersebut, atau hapus data aplikasi (ini juga menghapus akun dan favorit lokal).

## Catatan

- **Foto destinasi**: kolom `image_url` di data seed masih kosong, sehingga
  tampil placeholder hijau. Isi dengan tautan foto (https) agar gambar tampil.
- **Koordinat** destinasi bersifat perkiraan; cek ulang di peta sebelum rilis.
- **Peta 3D** menampilkan relief terrain Garut dengan MapLibre GL JS di dalam
  aplikasi; peta daring memerlukan koneksi internet.
- Tombol arah pada setiap destinasi membuka rute dari lokasi pengguna ke
  destinasi tersebut di Google Maps. Jika aplikasi Google Maps terpasang,
  tautannya akan membukanya; selain itu tautan dibuka di browser.
- **Pemutar audio** memakai MP3 destinasi dan tetap berjalan saat aplikasi
  diminimalkan atau layar dikunci. Kontrol pemutaran tersedia di notifikasi
  media/layar kunci. Jika aplikasi ditutup paksa, Android dapat menghentikan
  pemutaran. Teks yang belum memiliki MP3 memakai text-to-speech perangkat;
  TTS memerlukan data suara Bahasa Indonesia dan bukan pemutar latar belakang.
- Ikon, jarak, dan warna mengikuti desain; avatar profil menampilkan inisial
  nama sampai pengguna memilih foto profil.
