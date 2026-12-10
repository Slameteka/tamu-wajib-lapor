# Flowchart Utama (Lengkap) — Private PKI + Full HTTPS Internal

> Alur kerja menyeluruh untuk slide utama presentasi. Dibagi 2 gambar, dihubungkan konektor lingkaran (1).
> Simbol: oval = mulai/selesai · lingkaran = konektor penghubung · belah ketupat = percabangan · jajargenjang = input/output · persegi = proses.

## Gambar 1 — Pondasi, persiapan, dan penyaringan Fail2ban

```mermaid
flowchart LR
    A([Mulai]) --> S0[Pondasi PKI:<br/>Root CA offline → Intermediate CA → provisioner ACME]
    S0 --> P[Persiapan Admin:<br/>daftar user mail + terbitkan sertifikat klien<br/>pasang Root CA di perangkat user]
    P --> B[/User akses layanan<br/>.kelompok.internal/]
    B --> FB{Fail2ban:<br/>IP user diblokir?<br/>brute force}
    FB -- Ya --> X[/Koneksi ditolak firewall/]
    X --> Z1([Selesai])
    FB -- Tidak --> C1(("1"))
```

➡️ **Lanjut ke Gambar 2 melalui konektor (1).**

## Gambar 2 — Resolusi, HTTPS, dan akses layanan

```mermaid
flowchart LR
    C2(("1")) --> C[Bind9 resolve nama + DNSSEC]
    C --> D[Sertifikat terbit otomatis via ACME<br/>layanan ber-HTTPS/TLS]
    D --> E{Layanan apa<br/>yang diakses?}

    E -- www<br/>halaman demo HTTPS --> F[Halaman HTTPS<br/>gembok hijau]
    F --> Z([Selesai])

    E -- webmail --> G{Login mail<br/>alice/bob valid?}
    G -- Tidak --> H[/Login ditolak<br/>Fail2ban catat percobaan/]
    G -- Ya --> I[Kirim/terima email ber-TLS<br/>Roundcube + MariaDB]
    H --> Z
    I --> Z

    E -- admin --> J{Sertifikat klien<br/>valid?}
    J -- Tidak --> K[/Akses ditolak/]
    J -- Ya --> N{Sertifikat<br/>sudah dicabut?}
    N -- Ya --> K
    N -- Tidak --> L[Masuk panel admin<br/>mTLS]
    K --> Z
    L --> Z
```

## Narasi singkat (untuk dibacakan)

**Gambar 1 — pondasi & gerbang:**
1. **Pondasi PKI:** CA dua tingkat — **Root CA** (offline) menandatangani **Intermediate CA** (online) yang punya **provisioner ACME**.
2. **Persiapan admin (sekali):** daftar akun user mail, terbitkan sertifikat klien untuk akses admin, pasang Root CA di perangkat user.
3. User mengakses layanan internal.
4. **Fail2ban** menjaga gerbang: IP yang berulang kali gagal login (brute force) **diblokir** sebelum menyentuh layanan. Jika lolos → lanjut ke konektor **(1)**.

**Gambar 2 — resolusi & akses:**
5. **Bind9** me-resolve nama (tervalidasi **DNSSEC**).
6. Semua layanan ber-HTTPS memakai sertifikat **CA sendiri** (terbit otomatis via **ACME/step-ca**).
7. Tergantung layanan:
   - **www** → halaman demo HTTPS (bukti gembok hijau dari CA sendiri).
   - **webmail** → perlu **login akun mail**; percobaan gagal ikut dipantau Fail2ban.
   - **admin** → **mTLS**: hanya sertifikat klien yang valid **dan belum dicabut** (revocation) yang boleh masuk.
