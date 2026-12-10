# Flowchart Cara Kerja Sistem — Private PKI + Full HTTPS Internal

> Untuk presentasi. Diagram memakai simbol flowchart standar (ANSI/ISO).
> Render otomatis di GitHub/VS Code (ekstensi Mermaid). Untuk slide, ekspor ke PNG/SVG via <https://mermaid.live>.

## Legenda simbol

| Simbol | Bentuk Mermaid | Makna |
|---|---|---|
| ⬭ Oval / stadium | `([ ... ])` | Terminator — Mulai / Selesai |
| ◇ Belah ketupat | `{ ... }` | Decision — percabangan ya/tidak |
| ▱ Jajargenjang | `[/ ... /]` | Input / Output (data) |
| ▭ Persegi panjang | `[ ... ]` | Process — langkah proses |

---

## 1. Flowchart utama — alur akses pengguna ke layanan

```mermaid
flowchart TD
    A([Mulai]) --> B[/Pengguna memasukkan alamat<br/>layanan .kelompok.internal/]
    B --> C[Permintaan dikirim ke VPS]
    C --> D{Nama domain<br/>bisa di-resolve?}
    D -- Tidak --> E[/Tampilkan error:<br/>DNS tidak ditemukan/]
    E --> Z([Selesai])
    D -- Ya --> F[Bind9 menjawab IP VPS<br/>DNSSEC tervalidasi]
    F --> G{Root CA terpasang<br/>di perangkat klien?}
    G -- Tidak --> H[/Browser menampilkan<br/>peringatan Not Secure/]
    H --> Z
    G -- Ya --> I[TLS handshake dengan<br/>sertifikat dari CA sendiri]
    I --> J{Layanan apa<br/>yang diakses?}
    J -- www / webmail --> K[Tampilkan halaman<br/>HTTPS gembok hijau]
    J -- admin --> L{Klien kirim sertifikat<br/>klien yang valid?}
    L -- Tidak --> M[/Akses ditolak<br/>403 / handshake gagal/]
    M --> Z
    L -- Ya --> N{Sertifikat klien<br/>sudah dicabut?}
    N -- Ya --> M
    N -- Tidak --> O[Tampilkan panel admin<br/>whoami menampilkan identitas]
    K --> Z
    O --> Z
```

---

## 2. Flowchart penerbitan sertifikat otomatis (ACME)

```mermaid
flowchart TD
    A([Mulai]) --> B[certbot minta sertifikat<br/>untuk nama layanan]
    B --> C[/Kirim order ACME<br/>ke step-ca:9000/]
    C --> D[step-ca kirim<br/>challenge HTTP-01 + token]
    D --> E[certbot menulis token ke<br/>webroot /opt/lampp/acme]
    E --> F[step-ca mengakses token<br/>lewat Apache port 80]
    F --> G{Token cocok<br/>dan domain valid?}
    G -- Tidak --> H[/Terbitkan gagal<br/>catat error/]
    H --> Z([Selesai])
    G -- Ya --> I[Intermediate CA<br/>menandatangani sertifikat]
    I --> J[/Simpan sertifikat di<br/>/etc/letsencrypt/live/]
    J --> K[Deploy hook:<br/>reload Apache / Postfix / Dovecot]
    K --> L[Layanan memakai<br/>sertifikat baru]
    L --> Z
```

---

## 3. Flowchart mTLS + pencabutan sertifikat (panel admin)

```mermaid
flowchart TD
    A([Mulai]) --> B[/Klien membuka<br/>admin.kelompok.internal/]
    B --> C{Klien mengirim<br/>sertifikat klien?}
    C -- Tidak --> D[/Ditolak:<br/>SSLVerifyClient require/]
    D --> Z([Selesai])
    C -- Ya --> E{Rantai valid sampai<br/>Root CA kita?}
    E -- Tidak --> F[/Ditolak:<br/>sertifikat tidak tepercaya/]
    F --> Z
    E -- Ya --> G{Serial sertifikat ada di<br/>daftar dicabut / CRL?}
    G -- Ya --> H[/403 Forbidden/]
    H --> Z
    G -- Tidak --> I[Izinkan akses]
    I --> J[/Tampilkan whoami.shtml:<br/>identitas + serial + verify/]
    J --> Z
```

### Sub-alur: proses pencabutan oleh admin

```mermaid
flowchart TD
    A([Mulai]) --> B[Admin jalankan<br/>step ca revoke]
    B --> C[step-ca menandai<br/>sertifikat dicabut]
    C --> D{Metode blokir<br/>di Apache?}
    D -- CRL --> E[Ambil CRL ke crl.pem<br/>lalu reload Apache]
    D -- Daftar serial --> F[Tambah serial ke<br/>revoked_serials.txt]
    E --> G[Akses berikutnya<br/>dari sertifikat itu ditolak]
    F --> G
    G --> Z([Selesai])
```

---

## 4. Flowchart email + webmail (Roundcube)

```mermaid
flowchart TD
    A([Mulai]) --> B[/Alice login di<br/>webmail HTTPS/]
    B --> C[Roundcube simpan sesi<br/>ke MariaDB]
    C --> D[Roundcube konek Dovecot<br/>IMAPS 993 TLS]
    D --> E{Login IMAP<br/>berhasil?}
    E -- Tidak --> F[/Tampilkan error login/]
    F --> Z([Selesai])
    E -- Ya --> G[/Alice tulis & kirim<br/>email ke Bob/]
    G --> H[Roundcube kirim via<br/>Postfix SMTP 587 + SASL TLS]
    H --> I[Postfix simpan ke<br/>Maildir milik Bob]
    I --> J[/Bob login & buka inbox/]
    J --> K[Email dari Alice<br/>tampil di inbox Bob]
    K --> Z
```

---

## 5. Flowchart validasi DNS (DNSSEC + Unbound)

```mermaid
flowchart TD
    A([Mulai]) --> B[/Klien kirim query<br/>www.kelompok.internal/]
    B --> C[Unbound :5353<br/>teruskan ke Bind9 :53]
    C --> D[Bind9 jawab<br/>A record + RRSIG]
    D --> E{Tanda tangan cocok<br/>dengan trust-anchor DS?}
    E -- Tidak --> F[/Jawaban ditolak<br/>validasi gagal/]
    F --> Z([Selesai])
    E -- Ya --> G[Set flag ad<br/>authenticated data]
    G --> H[/Kembalikan jawaban<br/>tervalidasi ke klien/]
    H --> Z
```

---

## 6. Flowchart urutan sistem saat boot (startup)

```mermaid
flowchart TD
    A([VPS menyala]) --> B[chrony<br/>sinkron waktu]
    B --> C[named / Bind9<br/>layanan DNS]
    C --> D[step-ca<br/>Certificate Authority]
    D --> E[XAMPP<br/>Apache + MariaDB]
    E --> F[Postfix + Dovecot<br/>layanan mail]
    F --> G[Fail2ban + Unbound]
    G --> H{Semua service<br/>active running?}
    H -- Tidak --> I[/Catat di systemctl --failed<br/>lalu perbaiki/]
    I --> H
    H -- Ya --> J([Sistem siap])
```

---

## Catatan untuk presentasi

- **Diagram 1** cocok sebagai slide "cara kerja sistem secara keseluruhan".
- **Diagram 2–5** untuk menjelaskan fitur unggulan: ACME otomatis, mTLS+revocation, mail TLS, DNSSEC.
- **Diagram 6** menjawab pertanyaan "apa yang terjadi saat server reboot".
- Cara ekspor ke gambar: buka <https://mermaid.live>, tempel kode satu blok ```mermaid```, lalu Download PNG/SVG untuk ditempel ke slide.
