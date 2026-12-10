# Flowchart Utama (Garis Besar) — Private PKI + Full HTTPS Internal

> Alur pokok cara kerja sistem untuk 1 slide presentasi.
> Simbol: oval = mulai/selesai · belah ketupat = percabangan · jajargenjang = input/output · persegi = proses.

```mermaid
flowchart TD
    A([Mulai]) --> B[/Pengguna akses layanan<br/>.kelompok.internal/]
    B --> C[Bind9 resolve nama<br/>ke IP VPS]
    C --> D[step-ca terbitkan sertifikat<br/>otomatis via ACME]
    D --> E[Layanan pakai HTTPS/TLS<br/>dari CA sendiri]
    E --> F{Perlu akses<br/>admin?}
    F -- Tidak --> G[Akses www / webmail / mail<br/>gembok hijau, aman]
    F -- Ya --> H{Punya sertifikat klien<br/>yang valid & tidak dicabut?}
    H -- Tidak --> I[/Akses ditolak/]
    H -- Ya --> J[Masuk panel admin<br/>mTLS]
    G --> Z([Selesai])
    I --> Z
    J --> Z
```

## Narasi singkat (untuk dibacakan)

1. Pengguna membuka layanan internal (contoh `www.kelompok.internal`).
2. **Bind9** menerjemahkan nama domain ke IP server.
3. **step-ca** (CA sendiri) sudah menerbitkan sertifikat otomatis lewat **ACME**, jadi semua layanan ber-HTTPS tanpa peringatan.
4. Layanan biasa (web, webmail, mail) langsung bisa diakses dengan aman.
5. Layanan **admin** dilindungi **mTLS**: hanya pemegang sertifikat klien yang valid (dan belum dicabut) yang boleh masuk.
