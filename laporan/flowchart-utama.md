# Flowchart Utama (Garis Besar) — Private PKI + Full HTTPS Internal

> Alur pokok cara kerja sistem untuk 1 slide presentasi.
> Simbol: oval = mulai/selesai · belah ketupat = percabangan · jajargenjang = input/output · persegi = proses.

```mermaid
flowchart TD
    A([Mulai]) --> P[Persiapan oleh Admin:<br/>daftar akun user mail + terbitkan sertifikat klien<br/>pasang Root CA di perangkat user]
    P --> B[/User akses layanan<br/>.kelompok.internal/]
    B --> C[Bind9 resolve nama<br/>ke IP VPS]
    C --> D[Layanan pakai HTTPS/TLS<br/>dari CA sendiri via ACME]
    D --> E{Layanan apa<br/>yang diakses?}

    E -- www --> F[Tampilkan halaman HTTPS<br/>gembok hijau]
    F --> Z([Selesai])

    E -- webmail --> G{User login mail<br/>alice/bob valid?}
    G -- Tidak --> H[/Login ditolak/]
    G -- Ya --> I[Akses inbox:<br/>kirim/terima email ber-TLS]
    H --> Z
    I --> Z

    E -- admin --> J{Punya sertifikat klien<br/>valid & tidak dicabut?}
    J -- Tidak --> K[/Akses ditolak/]
    J -- Ya --> L[Masuk panel admin<br/>mTLS]
    K --> Z
    L --> Z
```

## Narasi singkat (untuk dibacakan)

1. **Persiapan admin (sekali di awal):** admin mendaftarkan akun user mail (`alice`, `bob`), menerbitkan sertifikat klien untuk yang butuh akses admin, dan memasang Root CA di perangkat user. Tanpa ini, user belum bisa login webmail / masuk panel admin.
2. User membuka layanan internal (contoh `www.kelompok.internal`).
3. **Bind9** menerjemahkan nama domain ke IP server.
4. Semua layanan sudah ber-HTTPS memakai sertifikat dari **CA sendiri** (diterbitkan otomatis via **ACME/step-ca**), jadi tanpa peringatan.
5. Tergantung layanan:
   - **www** → langsung tampil, aman.
   - **webmail** → user harus **login akun mail** yang sudah didaftarkan admin.
   - **admin** → dilindungi **mTLS**: hanya pemegang **sertifikat klien** yang valid & belum dicabut yang boleh masuk.
