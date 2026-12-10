# Penjelasan Detail Alur Flowchart — Private PKI + Full HTTPS Internal

> Dokumen ini menjelaskan **cara kerja flowchart utama** (`flowchart-utama.md`) langkah demi langkah.
> Dipakai sebagai panduan bicara saat presentasi: tiap node flowchart dijelaskan apa yang terjadi, mengapa, dan buktinya.

---

## Konteks singkat

Sistem ini membangun **Certificate Authority (CA) sendiri** di satu VPS Ubuntu, lalu semua layanan internal (`www`, `webmail`, `admin`, `mail`, DNS) memakai sertifikat dari CA itu. Tujuannya: layanan internal yang domainnya tidak publik (`.internal`) tetap bisa HTTPS tepercaya tanpa peringatan, dengan penerbitan sertifikat otomatis (ACME), perlindungan akses (mTLS), dan keamanan berlapis (Fail2ban, DNSSEC).

Flowchart dibagi **2 gambar**, dihubungkan konektor lingkaran **(1)**:
- **Gambar 1** — pondasi sistem + penyaringan keamanan di gerbang.
- **Gambar 2** — resolusi nama, HTTPS, dan percabangan akses per layanan.

---

## GAMBAR 1 — Pondasi, persiapan, dan penyaringan Fail2ban

### 1. `([Mulai])` — Terminator
Titik awal. Menandakan sistem siap dan seorang user hendak mengakses layanan.

### 2. `[Pondasi PKI: Root CA offline → Intermediate CA → provisioner ACME]` — Proses
Ini **fondasi yang sudah dibangun admin sebelum sistem dipakai**, bukan langkah runtime:
- **Root CA** dibuat, lalu **kunci privatnya dipindahkan offline** (di-`shred` dari server). Root adalah akar kepercayaan; kalau bocor, seluruh PKI runtuh, maka disimpan di luar server.
- **Intermediate CA** ditandatangani oleh Root dan berjalan online di `step-ca`. Inilah yang menerbitkan sertifikat sehari-hari. Kalau Intermediate bermasalah, cukup dicabut tanpa mengganti Root di semua perangkat.
- **Provisioner ACME** diaktifkan di `step-ca`, agar sertifikat bisa diminta otomatis oleh `certbot` (protokol ACME).
- **Bukti:** `curl https://ca.kelompok.internal:9000/health` → `{"status":"ok"}`.

### 3. `[Persiapan Admin: daftar user mail + terbitkan sertifikat klien + pasang Root CA]` — Proses
Langkah administratif sekali-jalan agar user bisa memakai layanan:
- **Daftar akun user mail** (`alice`, `bob`) dengan `adduser` → syarat login webmail.
- **Terbitkan sertifikat klien** (`.p12`) bagi user yang butuh akses panel admin → syarat mTLS.
- **Pasang Root CA** di perangkat user → agar browser/klien **mempercayai** sertifikat dari CA kita (tanpa ini muncul "Not Secure").

### 4. `[/User akses layanan .kelompok.internal/]` — Input/Output
User mengetik alamat layanan di browser/klien (contoh `www.kelompok.internal`). Permintaan menuju VPS.

### 5. `{Fail2ban: IP user diblokir? (brute force)}` — Decision
**Gerbang keamanan pertama.** Fail2ban memantau log; jika IP ini sebelumnya berulang kali gagal login (SSH/mail/web), IP tersebut sudah masuk daftar blokir.
- **Ya (diblokir)** → lanjut ke node 6 (ditolak).
- **Tidak** → lolos, lanjut ke konektor **(1)**.
- **Bukti:** `sudo fail2ban-client status sshd` menampilkan `Banned IP list`.

### 6. `[/Koneksi ditolak firewall/]` → `([Selesai])` — Output + Terminator
IP yang terblokir ditolak sebelum menyentuh layanan apa pun. Alur berakhir.

### 7. `(("1"))` — Konektor
Lingkaran penghubung. Menandai alur **berpindah ke Gambar 2**. Dipakai karena flowchart panjang, dipecah agar mudah dibaca di slide.

---

## GAMBAR 2 — Resolusi nama, HTTPS, dan akses layanan

### 8. `(("1"))` — Konektor (lanjutan)
Titik masuk dari Gambar 1. Alur dilanjutkan untuk user yang lolos Fail2ban.

### 9. `[Bind9 resolve nama + DNSSEC]` — Proses
**Bind9** menerjemahkan nama domain (`www.kelompok.internal`) menjadi IP VPS.
- Domain `.internal` tidak publik, jadi Bind9 yang jadi otoritasnya.
- **DNSSEC** menandatangani jawaban DNS sehingga tidak bisa dipalsukan; resolver bisa memvalidasi lewat trust-anchor.
- **Bukti:** `dig www.kelompok.internal +dnssec` menampilkan RRSIG; via Unbound, flag `ad` (authenticated data) muncul.

### 10. `[Sertifikat terbit otomatis via ACME, layanan ber-HTTPS/TLS]` — Proses
Sebelum diakses, tiap layanan sudah punya sertifikat yang **diterbitkan otomatis** oleh `certbot` dari `step-ca` lewat ACME (challenge HTTP-01). Sertifikat berumur pendek dan **diperpanjang otomatis**, jadi tidak ada risiko lupa renew.
- **Bukti:** `sudo certbot certificates` menampilkan sertifikat untuk `www/admin/webmail`, `mail`, `ns1`.

### 11. `{Layanan apa yang diakses?}` — Decision
Percabangan utama berdasarkan tujuan user: **www**, **webmail**, atau **admin**. Tiap cabang punya mekanisme autentikasi berbeda.

### Cabang A — `www` (halaman demo HTTPS)
#### 12. `[Halaman HTTPS gembok hijau]` — Proses → `Selesai`
`www` adalah **halaman demonstrasi**, bukan aplikasi. Fungsinya membuktikan bahwa HTTPS dari CA sendiri bekerja: browser yang sudah memasang Root CA menampilkan **gembok hijau tanpa peringatan**. Inilah milestone "M1" projek.
- **Bukti:** `openssl s_client -connect www...:443` → `Verify return code: 0 (ok)`; di browser rantai Root → Intermediate → server.

### Cabang B — `webmail` (Roundcube)
#### 13. `{Login mail alice/bob valid?}` — Decision
Webmail butuh **login akun mail** yang sudah didaftarkan admin.
- **Tidak** → node 14 (ditolak, dan percobaan dicatat Fail2ban → bisa memicu blokir di koneksi berikutnya).
- **Ya** → node 15.

#### 14. `[/Login ditolak, Fail2ban catat percobaan/]` — Output
Login gagal ditolak; Fail2ban (jail dovecot) menghitung percobaan gagal.

#### 15. `[Kirim/terima email ber-TLS, Roundcube + MariaDB]` — Proses → `Selesai`
User masuk inbox. Roundcube menyimpan sesi/data di **MariaDB**, mengambil email via **Dovecot (IMAPS 993)** dan mengirim via **Postfix (SMTP 587)** — semua dengan **TLS dari CA sendiri**.
- **Bukti:** login `alice`, kirim ke `bob`, `bob` menerima; `SELECT username FROM users;` menampilkan user yang pernah login.

### Cabang C — `admin` (panel mTLS)
#### 16. `{Sertifikat klien valid?}` — Decision
Panel admin memakai **mTLS**: server mewajibkan user **mengirim sertifikat klien** yang rantainya sampai ke CA kita.
- **Tidak** (tidak kirim / tidak tepercaya) → node 18 (ditolak).
- **Ya** → node 17.

#### 17. `{Sertifikat sudah dicabut?}` — Decision
Walau sertifikat valid, dicek apakah **sudah dicabut** (revocation) — misalnya laptop user hilang.
- **Ya (dicabut)** → node 18 (ditolak).
- **Tidak** → node 19 (diizinkan).
- **Bukti:** setelah `step ca revoke` + daftar serial/CRL, akses dari sertifikat itu menghasilkan 403.

#### 18. `[/Akses ditolak/]` → `Selesai` — Output
User tanpa sertifikat valid, atau dengan sertifikat yang dicabut, ditolak.

#### 19. `[Masuk panel admin mTLS]` → `Selesai` — Proses
User sah masuk. Halaman `whoami.shtml` menampilkan identitas dari sertifikat klien (nama, serial, status verifikasi).

---

## Ringkasan lapisan keamanan (untuk ditekankan saat presentasi)

| Lapisan | Node flowchart | Melindungi dari |
|---|---|---|
| Root CA offline | Pondasi PKI | Kebocoran akar kepercayaan |
| Fail2ban | Decision gerbang | Brute force / tebak password |
| DNSSEC | Resolve nama | Pemalsuan jawaban DNS |
| HTTPS/TLS dari CA sendiri | Semua layanan | Penyadapan & peringatan "Not Secure" |
| mTLS | Cabang admin | Akses tidak sah ke panel admin |
| Revocation | Decision "dicabut?" | Sertifikat yang bocor/hilang |

## Alur "happy path" (satu kalimat)
User lolos Fail2ban → namanya di-resolve Bind9 (DNSSEC) → terhubung HTTPS dengan sertifikat CA sendiri → tergantung layanan, masuk lewat login mail atau sertifikat klien (mTLS, dicek revocation) → mengakses layanan dengan aman.
