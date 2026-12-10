# Setoran Tahfidz Mansapa (Android)

Aplikasi Flutter Android untuk pencatatan siswa dan setoran hafalan/murajaah MAN 1 Palembang. Data siswa, catatan, dan foto disimpan di penyimpanan aplikasi pada HP (offline-first).

## Fitur
- Daftar siswa: nomor urut, nama, kelas, data hafalan sebelumnya, nomor WhatsApp, dan foto; tambah/edit.
- Setoran: pilih siswa, tampilkan kelas/foto/data hafalan, tanggal otomatis (dapat diubah melalui kalender), jenis setoran/murajaah, catatan ketikan, dokumentasi dari kamera atau galeri; tambah/edit.
- Laporan: PDF ukuran A4 untuk periode bulanan atau semester, semua siswa atau siswa terpilih; tersedia ekspor ringkasan Word `.doc`.
- Tema hijau dan halaman pembuka berfoto gedung MAN 1 Palembang.

## Build APK dari HP melalui GitHub Actions
1. Buat repository GitHub baru, misalnya `setoran-tahfidz-mansapa`.
2. Ekstrak ZIP ini. Buka folder `buku_setoran_tahfidz`.
3. Unggah **isi folder** tersebut ke root repository GitHub (jangan unggah folder pembungkus `buku_setoran_tahfidz` sebagai satu folder). Pastikan `pubspec.yaml`, `lib/`, `android/`, dan `.github/` terlihat langsung di halaman utama repository.
4. Buka tab **Actions**, pilih workflow **Build APK Android**, lalu tekan **Run workflow**.
5. Setelah proses selesai, buka hasil run dan unduh artifact `SETORAN-TAHFIDZ-MANSAPA-APK`. Ekstrak artifact ZIP, lalu pasang `app-release.apk` di HP Android.

## Catatan aset visual
Foto gedung pada halaman pembuka dimuat dari tautan portal data sekolah Kemendikdasmen sehingga memerlukan internet untuk menampilkannya. Saat offline, aplikasi tetap dapat digunakan tetapi foto pembuka menampilkan latar hijau. Ikon lambang pada pembuka saat ini berupa ikon sekolah sementara; ganti dengan berkas logo resmi MAN 1 Palembang setelah file logo resmi tersedia.

## Penyimpanan dan cadangan
Data disimpan lokal pada database aplikasi dan folder dokumen privat aplikasi. Hapus data aplikasi/uninstall dapat menghapus data lokal; ekspor laporan secara berkala untuk arsip.
