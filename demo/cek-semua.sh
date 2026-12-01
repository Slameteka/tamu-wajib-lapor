#!/bin/bash
echo "== Status layanan =="
for s in chrony named step-ca xampp postfix dovecot fail2ban; do
  printf "%-10s %s\n" "$s" "$(systemctl is-active $s)"
done
echo; echo "== XAMPP =="; /opt/lampp/lampp status 2>&1 | head -n 8
echo; echo "== Port mendengarkan =="
ss -tlnp | grep -E ':(22|53|80|443|853|9000|25|587|993|3306)\b' | awk '{print $4}' | sort -u
echo; echo "== Uji cepat =="
printf "DNS                    : "; dig +short www.kelompok.internal | head -1
printf "CA health              : "; curl -s https://ca.kelompok.internal:9000/health; echo
printf "HTTPS www (kode)       : "; curl -s -o /dev/null -w "%{http_code}\n" https://www.kelompok.internal
printf "mTLS tanpa sertifikat  : "; curl -s -o /dev/null -w "%{http_code} (000 atau 400 = ditolak)\n" https://admin.kelompok.internal/whoami.shtml
printf "IMAPS                  : "; echo | openssl s_client -connect mail.kelompok.internal:993 -CAfile /etc/step-ca/certs/root_ca.crt 2>/dev/null | grep "Verify return code"
echo; sudo certbot certificates 2>/dev/null | grep -E "Domains|Expiry"
