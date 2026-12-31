<div align="center">

# CodeBook

Temukan, jelajahi, dan simpan referensi akademik dalam satu aplikasi.

[![Flutter](https://img.shields.io/badge/Flutter-stable-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.14.4%2B-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Android](https://img.shields.io/badge/Android-supported-3DDC84?logo=android&logoColor=white)](#download)
[![Windows](https://img.shields.io/badge/Windows-supported-0078D6?logo=windows&logoColor=white)](#download)
[![Linux](https://img.shields.io/badge/Linux-supported-FCC624?logo=linux&logoColor=black)](#download)
[![MIT License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Latest release](https://img.shields.io/github/v/release/codetfamz8/codebook)](https://github.com/codetfamz8/codebook/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/codetfamz8/codebook/total)](https://github.com/codetfamz8/codebook/releases)

</div>

## Download

### [⬇️ Download Versi Terbaru](https://github.com/codetfamz8/codebook/releases/latest)

| Platform | Download | Cara Install |
| --- | --- | --- |
| Android | [CodeBook-Android.apk](https://github.com/codetfamz8/codebook/releases/latest/download/CodeBook-Android.apk) | Buka APK yang diunduh, izinkan instalasi dari sumber ini bila diminta, lalu ikuti petunjuk di perangkat. |
| Windows | [CodeBook-Windows.zip](https://github.com/codetfamz8/codebook/releases/latest/download/CodeBook-Windows.zip) | Ekstrak ZIP ke folder pilihan, lalu jalankan `codebook.exe` di dalamnya. Biarkan file pendamping tetap bersama aplikasi. |
| Linux | [CodeBook-Linux.tar.gz](https://github.com/codetfamz8/codebook/releases/latest/download/CodeBook-Linux.tar.gz) | Ekstrak arsip, lalu jalankan `./codebook` dari folder hasil ekstrak. GTK 3 diperlukan. |

Tautan di atas selalu mengarah ke rilis stabil terbaru. Catatan rilis dan aset untuk versi lain tersedia di [halaman Releases](https://github.com/codetfamz8/codebook/releases).

## Fitur

- Cari karya ilmiah melalui OpenAlex tanpa API key.
- Jelajahi jurnal, artikel, makalah, skripsi, preprint, laporan PKL/KKN, dan kategori akademik lainnya.
- Lihat metadata, abstrak, serta tautan artikel atau PDF akses terbuka bila tersedia.
- Simpan bookmark dan riwayat bacaan secara lokal.
- Gunakan mode terang atau gelap, dengan tata letak yang menyesuaikan layar kecil maupun lebar.

## Sumber data dan privasi

CodeBook mengambil metadata karya ilmiah dari [OpenAlex](https://openalex.org/) melalui API publiknya. Ketersediaan tautan PDF bergantung pada data sumber dan status akses terbuka masing-masing karya. Aplikasi tidak memerlukan API key OpenAlex. Preferensi dan data bookmark aplikasi disimpan lokal di perangkat.

## Menjalankan dari source

Pastikan Flutter stable dan toolchain untuk platform target sudah terpasang. Lihat panduan [instalasi Flutter](https://docs.flutter.dev/get-started/install) untuk prasyarat platform.

```sh
git clone https://github.com/codetfamz8/codebook.git
cd codebook
flutter pub get
flutter run
```

Untuk membuat build release secara lokal, gunakan salah satu perintah berikut:

```sh
flutter build apk --release
flutter build windows --release
flutter build linux --release
```

Build Linux memerlukan toolchain desktop Flutter dan GTK 3 development files. Untuk petunjuk build platform yang lebih lengkap, lihat dokumentasi Flutter masing-masing platform.

## Kontribusi dan laporan masalah

Saran, laporan bug, dan kontribusi sangat dihargai. Sebelum mengirim perubahan, jalankan `flutter analyze --no-fatal-infos` dan `flutter test`. Laporkan masalah melalui [GitHub Issues](https://github.com/codetfamz8/codebook/issues/new) dengan langkah reproduksi, platform, dan versi aplikasi bila memungkinkan.

## Lisensi

CodeBook dirilis di bawah [MIT License](LICENSE).
