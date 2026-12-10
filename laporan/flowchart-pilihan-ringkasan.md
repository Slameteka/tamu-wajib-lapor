# Pilihan Diagram Ringkasan — Private PKI + Full HTTPS Internal

> Tiga opsi untuk slide ikhtisar presentasi. Pilih salah satu (atau gabung).
> Simbol flowchart: oval = mulai/selesai · belah ketupat = percabangan · jajargenjang = input/output · persegi = proses.

---

## OPSI 1 — Mind-map ringkasan semua poin utama (1 gambar, semua fitur)

Cocok untuk slide "ikhtisar projek": menampilkan seluruh komponen sekaligus.

```mermaid
mindmap
  root((Private PKI +<br/>Full HTTPS Internal))
    PKI / CA
      Root CA offline
      Intermediate CA online
      ACME terbit otomatis
      Perpanjangan otomatis
      Revocation CRL / serial
    Web
      HTTPS www gembok hijau
      mTLS panel admin
      Redirect HTTP ke HTTPS
    DNS Bind9
      Zona kelompok.internal
      DNSSEC tervalidasi
      DoT port 853
      Record CAA
      Unbound resolver
    Mail
      Postfix SMTP TLS
      Dovecot IMAPS TLS
      Roundcube webmail
      MariaDB database
    Keamanan Operasional
      Fail2ban anti brute force
      UFW firewall
      chrony sinkron waktu
      Root key offline
```

---

## OPSI 2 — Flowchart utama LENGKAP (alur + hierarki CA + revocation)

Cocok untuk slide "cara kerja menyeluruh": alur runtime plus pondasi PKI dan pencabutan.

```mermaid
flowchart TD
    A([Mulai]) --> S0[Pondasi PKI:<br/>Root CA offline → Intermediate CA → provisioner ACME]
    S0 --> P[Persiapan Admin:<br/>daftar user mail + terbitkan sertifikat klien<br/>pasang Root CA di perangkat user]
    P --> B[/User akses layanan<br/>.kelompok.internal/]
    B --> C[Bind9 resolve nama + DNSSEC]
    C --> D[Sertifikat terbit otomatis via ACME<br/>layanan ber-HTTPS/TLS]
    D --> E{Layanan apa<br/>yang diakses?}

    E -- www --> F[Halaman HTTPS gembok hijau]
    F --> Z([Selesai])

    E -- webmail --> G{Login mail<br/>valid?}
    G -- Tidak --> H[/Ditolak/]
    G -- Ya --> I[Kirim/terima email ber-TLS<br/>Roundcube + MariaDB]
    H --> Z
    I --> Z

    E -- admin --> J{Sertifikat klien valid?}
    J -- Tidak --> K[/Ditolak/]
    J -- Ya --> N{Sertifikat<br/>sudah dicabut?}
    N -- Ya --> K
    N -- Tidak --> L[Masuk panel admin mTLS]
    K --> Z
    L --> Z
```

---

## OPSI 3 — Flowchart utama RINGKAS (garis besar, versi saat ini)

Cocok untuk slide pembuka: hanya alur pokok, mudah dicerna.

```mermaid
flowchart TD
    A([Mulai]) --> P[Persiapan Admin:<br/>daftar user + sertifikat klien + Root CA]
    P --> B[/User akses layanan<br/>.kelompok.internal/]
    B --> C[Bind9 resolve nama ke IP VPS]
    C --> D[Layanan ber-HTTPS/TLS<br/>dari CA sendiri via ACME]
    D --> E{Perlu akses admin?}
    E -- Tidak --> G[Akses www / webmail / mail<br/>aman, gembok hijau]
    E -- Ya --> H{Punya sertifikat klien<br/>valid & tidak dicabut?}
    H -- Tidak --> I[/Akses ditolak/]
    H -- Ya --> J[Masuk panel admin mTLS]
    G --> Z([Selesai])
    I --> Z
    J --> Z
```

---

## Perbandingan singkat

| Opsi | Bentuk | Kelebihan | Kapan dipakai |
|---|---|---|---|
| 1 | Mind-map | Semua fitur terlihat sekaligus | Slide ikhtisar / daftar fitur |
| 2 | Flowchart lengkap | Alur + PKI + revocation dalam satu alur | Slide "cara kerja menyeluruh" |
| 3 | Flowchart ringkas | Paling mudah dicerna, cepat | Slide pembuka |

> Tips: banyak presentasi memakai **Opsi 1 di awal** (kenalkan cakupan projek), lalu **Opsi 3** (alur pokok), dan simpan **6 flowchart detail** (`flowchart-presentasi.md`) untuk bagian penjelasan fitur.
