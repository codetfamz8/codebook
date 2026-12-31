# CodeBook

![Android](https://img.shields.io/badge/Android-available-3DDC84?logo=android&logoColor=white)
![Windows](https://img.shields.io/badge/Windows-desktop-0078D6?logo=windows&logoColor=white)
![Linux](https://img.shields.io/badge/Linux-desktop-FCC624?logo=linux&logoColor=black)

CodeBook membantu mahasiswa menjelajahi literatur akademik dari OpenAlex, menyimpan bookmark, dan membuka artikel atau PDF.

## Download

Build Android, Windows, dan Linux tersedia sebagai artifact pada tab [Actions](https://github.com/codetfamz8/codebook/actions). Buka workflow **Build CodeBook**, pilih run yang berhasil, lalu unduh artifact platform yang diinginkan.

- **Windows:** unduh `CodeBook-Windows`, extract ZIP, lalu jalankan `codebook.exe`. Simpan seluruh file hasil extract dalam folder yang sama.
- **Linux:** unduh `CodeBook-Linux`, extract TAR.GZ, lalu jalankan file `codebook` dari folder hasil extract. Pastikan dependensi GTK 3 tersedia pada sistem.
- **Android:** unduh artifact `CodeBook-Android` untuk memperoleh APK release.

## Menjalankan dari source

Pasang Flutter stable, kemudian jalankan:

```sh
flutter pub get
flutter run
```

Pada layar lebar, CodeBook menampilkan NavigationRail dan daftar hasil Jelajah dalam grid.
