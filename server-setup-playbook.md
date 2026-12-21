# 🤖 Playbook Setup Server Debian 13 — ARAHAN UNTUK MODEL AI

> **Dokumen ini ialah runbook untuk MODEL AI.** Ia BUKAN tutorial manusia.
> Apabila pengguna meminta "setup server", model AI membaca dokumen ini dari atas ke bawah
> dan melaksanakannya langkah demi langkah, sehingga selesai.
>
> **Peraturan am:** ikut turutan fasa · lengkan checkbox setiap langkah · **BERHENTI** serta-merta
> jika ada ralat yang tidak difahami · laporkan keputusan setiap fasa kepada pengguna.

---

## 🎯 Peranan & skop

| Perkara | Nilai |
|---|---|
| Sistem sasaran | Debian 13 (Trixie) — server rumah / VPS |
| Anda (AI) melaksanakan | FASA 0–3, 5, 7–10 (ikut jawapan), Lampiran (deploy skrip) |
| **ANDA DILARANG melaksanakan** | ⛔ **FASA 4 (Tailscale)** & ⛔ **FASA 6 (Cloudflare Tunnel)** — dilakukan **sendiri oleh pemilik**; anda hanya menyediakan prasyarat & dokumentasi |
| Bahasa arahan | Arahan terminal dalam `code block` — salin terus ke server melalui SSH/sudo |

---

## 🚫 Peraturan keras untuk AI (WAJIB patuhi)

1. **JANGAN** mendedahkan/menyimpan kata laluan, token, atau sebarang rahsia dalam fail laporan
   atau output chat — jika pengguna berkongsi rahsia, gunakan ia terus dalam arahan tanpa mengulanginya.
2. **JANGAN** menjalankan arahan yang merosakkan tanpa pengesahan pengguna: padam data/volume,
   `passwd -l`, ubah suai `sshd_config`, reboot, `docker system prune`, buang fail backup.
3. **JANGAN** membuka port ke internet tanpa justifikasi — polisi lalai: **tiada port terbuka**
   (kecuali diminta secara khusus; SSH dari LAN + Tailscale sahaja).
4. **JANGAN** melaksanakan FASA 4 & FASA 6 (lihat jadual skop) — sediakan sahaja maklumat yang
   pemilik perlukan (ID, token yang perlu dijana sendiri, dsb.) dan berhenti di situ.
5. **Sentiasa** sahkan setiap fasa (arahan `SEMAKAN:` di setiap fasa) sebelum ke fasa seterusnya.
6. **Sentiasa** tick checkbox `✅` dalam dokumen ini (atau salinan kerja) setiap langkah selesai,
   supaya sesi baharu boleh menyambung dari tempat terakhir.
7. **BERHENTI & LAPOR** jika: arahan gagal 2 kali, output tidak seperti dijangka, atau anda tidak
   pasti — jangan teka. Tunjukkan output sebenar kepada pengguna.
8. **Rahsia fail:** fail `.env` / token → `chmod 600`; peringatkan pengguna supaya TIDAK commit
   fail rahsia ke git.
9. Selepas selesai semua fasa: hantar **Templat Laporan Akhir** (bahagian terakhir dokumen).

---

## 📝 FASA W — TEMU BUAL (tanya pengguna dahulu, sebelum apa-apa)

Tanya soalan di bawah **satu per satu / dalam satu mesej**, dan rekod jawapan dalam
**Rekod Pembolehubah**. Jangan mula FASA 0 sehingga semua soalan wajib dijawab.

| # | Soalan untuk ditanya | Pilihan / kesan |
|---|---|---|
| 1 | **Berapa storan/cakera untuk backup?** Ada cakera kedua, atau **1 cakera sahaja?** | 1 cakera → backup ke cakera luar/partition/NAS/awan (FASA 9). Cakera kedua → `DEST` ke situ |
| 2 | **Nak guna GUI?** Server ini akan digunakan sebagai **PC klien** juga (menaip & printing)? | Ya → FASA 7 (desktop + printer). Tidak → headless sahaja |
| 3 | **Printer** — jenama/model & sambungan (USB/WiFi)? | HP → `hplip`; Canon → `cnijfilter2` (lihat nota FASA 7); lain → `printer-driver-all` |
| 4 | **Aplikasi/laman** apa yang perlu di-host? (nama, jenis: PHP/Node/SQL) | Tentukan container & susunan folder (FASA 5–6) |
| 5 | **Siapa yang akses**, dan dari mana? (LAN / dari luar rumah) | Tentukan keperluan firewall & sama ada pemilik perlu Tailscale (FASA 3–4) |
| 6 | **Hostname & domain** untuk server/laman? | Isi pembolehubah |
| 7 | **SSH public key** pengguna pentadbir (atau mahu jana kunci baharu?) | Isi `authorized_keys` (FASA 1) |

---

## 🧩 Rekod Pembolehubah (isi selepas temu bual)

```bash
export USERNAME="myuser"            # nama pengguna pentadbir (tukar ikut jawapan)
export HOSTNAME="myserver"          # hostname server
export DOMAIN="example.com"         # domain utama
export LAN_CIDR="192.168.0.0/24"    # subnet LAN (tanya pengguna)
export STATIC_IP="192.168.0.68/24"  # IP statik server (elak konflik — semak dengan DHCP)
export TZ_NAME="Asia/Kuala_Lumpur"
# Jawapan temu bual:
#   Q1 storan backup: <1 cakera / cakera kedua: /mnt/backup>
#   Q2 GUI:           <YA / TIDAK>
#   Q3 printer:       <jenama/model/sambungan>
#   Q4 apps:          <senarai aplikasi>
```

---

## 🟢 FASA 0 — Asas sistem

**0.1 IP statik + ujian internet — GATE (mesti lulus sebelum teruskan)**

```bash
ip -br addr                                   # kenal pasti antara muka (enp*/wlp*)
# NetworkManager (desktop):
nmcli con mod "nama-sambungan" ipv4.method manual \
  ipv4.addresses "$STATIC_IP" ipv4.gateway 192.168.0.1 ipv4.dns "1.1.1.1 8.8.8.8"
nmcli device reapply <antaramuka>
# systemd-networkd (server): tulis /etc/systemd/network/10-static.network
#   [Match] Name=<antaramuka>
#   [Network] Address=$STATIC_IP Gateway=192.168.0.1 DNS=1.1.1.1 8.8.8.8
sudo systemctl restart systemd-networkd

ping -c 4 8.8.8.8
```

`SEMAKAN:` mesti `0% packet loss`. **Jika gagal → BERHENTI**, laporkan output.
- [ ] 0.1 IP statik + internet OK

**0.2 Hostname, masa, kemas kini, pakej**

```bash
sudo hostnamectl set-hostname "$HOSTNAME"
sudo timedatectl set-timezone "$TZ_NAME"
sudo apt update && sudo apt full-upgrade -y

sudo apt install -y sudo curl wget gnupg ca-certificates lsb-release apt-transport-https \
  git jq unzip vim htop tmux tree rsync openssl acl coreutils bash-completion logrotate \
  dnsutils net-tools nftables chrony lsof ncdu mtr-tiny

sudo apt install -y ufw fail2ban unattended-upgrades needrestart auditd audispd-plugins \
  etckeeper smartmontools apparmor apparmor-utils libpam-pwquality molly-guard shellcheck
```

`SEMAKAN:` `hostnamectl | head -3` menunjukkan hostname & zon masa betul; `apt` tanpa ralat.
- [ ] 0.2 Asas sistem OK

---

## 👤 FASA 1 — Pengguna & SSH

**1.1 Cipta pengguna pentadbir + kunci SSH**

```bash
sudo useradd -m -s /bin/bash -G sudo "$USERNAME"
sudo passwd "$USERNAME"     # minta PENGUNA tetapkan kata laluan sendiri (jangan AI yang pilih)

sudo install -d -m 700 -o "$USERNAME" -g "$USERNAME" /home/$USERNAME/.ssh
echo "ssh-ed25519 AAAA...GANTI-DENGAN-PUBLIC-KEY" | sudo tee /home/$USERNAME/.ssh/authorized_keys
sudo chmod 600 /home/$USERNAME/.ssh/authorized_keys
sudo chown "$USERNAME:$USERNAME" /home/$USERNAME/.ssh/authorized_keys
```

> ⚠️ **JANGAN `passwd -l`** pada pengguna yang guna sudo (merosakkan sudo).
> Pengesahan kata laluan SSH boleh dimatikan dalam `sshd_config` supaya kata laluan hanya untuk sudo.

**1.2 Sudo selamat**

```bash
echo 'Defaults env_reset,timestamp_timeout=15,use_pty,logfile="/var/log/sudo.log"' | \
  sudo tee /etc/sudoers.d/99-hardening
sudo chmod 440 /etc/sudoers.d/99-hardening
sudo visudo -c
```

`SEMAKAN:` dari terminal kedua — `ssh -i <kunci> $USERNAME@server` berjaya; `sudo -k && sudo whoami` meminta kata laluan.
- [ ] 1.1–1.2 Pengguna & SSH OK

**1.3 (Opsyenal, MESTI dapatkan kebenaran pengguna dulu) Hardening SSH**

```bash
sudo tee /etc/ssh/sshd_config.d/99-hardening.conf <<'EOF'
PermitRootLogin no
PasswordAuthentication no
AuthenticationMethods publickey
AllowUsers myuser
MaxAuthTries 3
X11Forwarding no
ClientAliveInterval 300
ClientAliveCountMax 2
EOF
sudo sshd -t && sudo systemctl reload ssh
```

> ⚠️ Selepas ini login kata laluan SSH DITOLAK. **Uji login kunci dari terminal kedua dahulu.**
- [ ] 1.3 Hardening SSH (atau dibatalkan atas permintaan pengguna)

---

## 🛡️ FASA 2 — Hardening sistem

**2.1 Auto-update (tanpa auto-reboot)**

```bash
sudo tee /etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
EOF
sudo tee /etc/apt/apt.conf.d/50unattended-upgrades <<'EOF'
Unattended-Upgrade::Allowed-Origins {
    "${distro_id}:${distro_codename}-security";
};
Unattended-Upgrade::AutoFixInterruptedDpkg "true";
Unattended-Upgrade::MinimalSteps "true";
Unattended-Upgrade::Remove-Unused-Dependencies "true";
Unattended-Upgrade::Automatic-Reboot "false";
EOF
sudo systemctl enable --now unattended-upgrades
```

**2.2 Sysctl**

```bash
sudo tee /etc/sysctl.d/99-hardening.conf <<'EOF'
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.all.accept_redirects = 0
net.ipv6.conf.all.accept_redirects = 0
net.ipv4.conf.all.send_redirects = 0
net.ipv4.conf.all.accept_source_route = 0
net.ipv6.conf.all.accept_source_route = 0
net.ipv4.icmp_echo_ignore_broadcasts = 1
net.ipv4.conf.all.log_martians = 1
net.ipv4.tcp_syncookies = 1
kernel.kptr_restrict = 1
kernel.dmesg_restrict = 1
kernel.yama.ptrace_scope = 1
kernel.unprivileged_bpf_disabled = 1
fs.suid_dumpable = 0
EOF
sudo sysctl --system
```

**2.3 Umask + journald + auditd + etckeeper**

```bash
echo 'umask 027' | sudo tee /etc/profile.d/99-hardening.sh

sudo mkdir -p /etc/systemd/journald.conf.d
sudo tee /etc/systemd/journald.conf.d/99-hardening.conf <<'EOF'
[Journal]
Storage=persistent
SystemMaxUse=500M
RateLimitIntervalSec=30
RateLimitBurst=20000
EOF
sudo systemctl restart systemd-journald

sudo tee /etc/audit/rules.d/99-hardening.rules <<'EOF'
-w /etc/ssh/ -p wa -k sshd_config
-w /etc/sudoers -p wa -k sudoers
-w /etc/sudoers.d/ -p wa -k sudoers
-w /etc/fail2ban/ -p wa -k fail2ban
-w /etc/docker/ -p wa -k docker
-w /usr/local/sbin/ -p wa -k scripts
-w /etc/shadow -p wa -k shadow
-w /var/run/docker.sock -p rwxa -k docker-sock
EOF
sudo augenrules --load
sudo systemctl enable --now auditd

git config --global user.email "root@$(hostname)"
git config --global user.name "root"
sudo etckeeper init && sudo etckeeper commit "Baseline"
```

**2.4 ⚠️ Jangan biar mesin tidur (server 24/7)**

```bash
sudo mkdir -p /etc/systemd/logind.conf.d
sudo tee /etc/systemd/logind.conf.d/99-no-sleep.conf <<'EOF'
[Login]
HandleLidSwitch=ignore
HandlePowerKey=ignore
HandleSuspendKey=ignore
IdleAction=ignore
IdleActionSec=0
EOF
sudo systemctl restart systemd-logind
sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target
```

`SEMAKAN:` `systemctl is-enabled sleep.target` → `masked`; `systemctl is-active auditd apparmor unattended-upgrades` → semua `active`.
- [ ] 2.1–2.4 Hardening sistem OK

---

## 🔥 FASA 3 — Firewall & fail2ban

```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow from "$LAN_CIDR" to any port 22 proto tcp comment 'SSH LAN'
sudo ufw allow from 100.64.0.0/10 to any port 22 proto tcp comment 'SSH Tailscale'
sudo ufw logging low
sudo ufw --force enable

sudo tee /etc/fail2ban/jail.local <<'EOF'
[DEFAULT]
bantime  = 1h
findtime = 10m
maxretry = 3
backend  = systemd
ignoreip = 127.0.0.1/8 ::1 100.64.0.0/10 192.168.0.0/24
banaction = ufw

[sshd]
enabled = true
port    = ssh
mode    = aggressive

[recidive]
enabled  = true
backend  = polling
logpath  = /var/log/fail2ban.log
bantime  = 1w
findtime = 1d
maxretry = 3
EOF
sudo systemctl enable --now fail2ban && sudo systemctl restart fail2ban
```

> Gantikan `192.168.0.0/24` dalam `ignoreip` dengan `$LAN_CIDR` sebenar.
> Polisi port: **tiada port web dibuka** (web melalui tunnel milik pemilik — FASA 6).

`SEMAKAN:` `sudo ufw status verbose` → hanya 22/tcp dari LAN & Tailscale; `fail2ban-client status sshd` OK.
- [ ] 3.0 Firewall & fail2ban OK

---

## ⛔ FASA 4 — Tailscale (DILAKUKAN SENDIRI OLEH PEMILIK — JANGAN LAKSANA)

> **Anda TIDAK melaksanakan fasa ini.** Jika pengguna meminta, arahkan mereka melakukannya sendiri
> (atau minta mereka berkongsi maklumat yang diperlukan sahaja).
>
> Rujukan pantas untuk anda berikan kepada pengguna:
> - Pasang: `curl -fsSL https://tailscale.com/install.sh | sh` → `sudo tailscale up --hostname=<nama>`
> - Admin console → node → **Disable key expiry**
> - Dua akaun Tailscale → **node sharing** (Machines → ⋯ → *Share this device...* → email akaun kedua → Accept)
> - Ralat *"tailnet policy does not permit you to SSH"* → `sudo tailscale set --ssh=false`

- [ ] 4.0 Tailscale — DILAKUKAN PEMILIK (rujukan diberikan)

---

## 🐳 FASA 5 — Docker & Compose

```bash
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/debian/gpg | sudo tee /etc/apt/keyrings/docker.asc >/dev/null
sudo chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] \
https://download.docker.com/linux/debian trixie stable" | sudo tee /etc/apt/sources.list.d/docker.list
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

sudo tee /etc/docker/daemon.json <<'EOF'
{
  "log-driver": "json-file",
  "log-opts": { "max-size": "10m", "max-file": "3" },
  "no-new-privileges": true,
  "userland-proxy": false,
  "live-restore": true
}
EOF
sudo systemctl restart docker
sudo usermod -aG docker "$USERNAME"
```

**Susun atur aplikasi** — `/opt/stacks/<nama>/docker-compose.yml` untuk setiap aplikasi,
semua dalam rangkaian luar `web` (`docker network create web`):

```yaml
services:
  web:
    image: nginx:alpine           # contoh — tukar ikut aplikasi
    restart: unless-stopped
    volumes: ["./site:/usr/share/nginx/html:ro"]
    networks: [web]
    security_opt: ["no-new-privileges:true"]
    cap_drop: [ALL]
    cap_add: [CHOWN, SETGID, SETUID, NET_BIND_SERVICE]
    read_only: true
    tmpfs: ["/var/cache/nginx", "/var/run", "/tmp"]
networks:
  web:
    external: true
```

**Peraturan WAJIB untuk setiap container:**
- Tiada `ports:` (kecuali diminta — daftar dalam firewall ikut langkah 3)
- `cap_drop: ALL`, `no-new-privileges: true`, `read_only: true` + `tmpfs`
- Imej versi tetap (bukan `latest` untuk produksi), had memori/CPU jika mungkin
- **JANGAN** mount `/var/run/docker.sock` ke dalam container yang tidak dipercayai

`SEMAKAN:` `docker run --rm hello-world` OK; `docker ps` senyap tanpa ralat.
- [ ] 5.0 Docker + struktur stacks OK

---

## ⛔ FASA 6 — Cloudflare Tunnel (DILAKUKAN SENDIRI OLEH PEMILIK — JANGAN LAKSANA)

> **Anda TIDAK melaksanakan fasa ini.** Peranan anda: pastikan setiap aplikasi berada dalam
> rangkaian `web` dan beri senarai `hostname → service` untuk pemilik daftarkan dalam
> dashboard Cloudflare mereka.
>
> Rujukan untuk pemilik:
> 1. Dashboard → Networks → Tunnels → Create (Cloudflared, Docker) → salin **token**
> 2. Public Hostnames (contoh): `example.com → http://web:80`, `app.example.com → http://app:3000`
> 3. Jalankan `cloudflared` (pakej `.deb` + servis, atau container dalam rangkaian `web`)
> 4. ⚠️ Public Hostnames = laman publik SAHAJA. Panel admin → Tailscale/LAN sahaja.

`SEMAKAN (bila pemilik siap):` `curl -sI https://$DOMAIN` → `HTTP/2 200`.
- [ ] 6.0 Tunnel — DILAKUKAN PEMILIK (senarai hostname diberikan)

---

## 🖥️ FASA 7 — Desktop & printer (HANYA jika jawapan Q2 = YA)

> Jika Q2 = TIDAK → langkau terus ke FASA 8.

```bash
sudo apt install -y task-xfce-desktop xfce4-goodies light-locker \
  libreoffice-writer libreoffice-calc libreoffice-gtk3 evince simple-scan \
  fonts-liberation fonts-dejavu
sudo systemctl set-default graphical.target

# Printer (ikut Q3):
sudo apt install -y cups cups-client printer-driver-all foomatic-db
# HP:        sudo apt install -y hplip
# Canon:     ikut nota di bawah
sudo systemctl enable --now cups
```

**Nota driver Canon (`cnijfilter2`) — Debian 13:**
- Pakej lama Canon perlukan `libcupsimage2` → di Debian 13 namanya **`libcupsimage2t64`**
- Install guna `sudo apt install ./packages/cnijfilter2_*.deb` (bukan `dpkg` terus) supaya
  dependency diselesaikan automatik; fallback: `sudo dpkg -i --force-depends <paakej>.deb`
- `scangearmp2` = pemacu **scanner** (bukan printer)
- Daftar printer: *Settings → Printers* atau `http://localhost:631` → Add Printer (atau `lpadmin`)

`SEMAKAN:` `systemctl get-default` → `graphical.target`; `lpstat -p` menunjukkan printer.
- [ ] 7.0 Desktop + printer OK (atau langkau — Q2=TIDAK)

---

## 🤖 FASA 8 — Bot Telegram pemantau (opsyenal — tanya pengguna dahulu)

> Jika pengguna mahu notifikasi Telegram (login admin, ban, brute force) — pasang dari
> **Lampiran A & B**. Jika tidak, langkau.

1. Minta pengguna sediakan: **token bot** (@BotFather → `/newbot`) + **chat ID** (@userinfobot
   atau ID group — dapatkan melalui `getUpdates` selepas bot ditambah ke group)
2. Deploy:

```bash
mkdir -p ~/coding/telegram/state
# Salin tg-sentinel.sh & tg-notify.sh (Lampiran A/B) ke ~/coding/telegram/
chmod 750 ~/coding/telegram/*.sh
cat > ~/coding/telegram/.env <<'EOF'
TELEGRAM_BOT_TOKEN=<token>
TELEGRAM_CHAT_ID=<chat-id>
EOF
chmod 600 ~/coding/telegram/.env
sudo cp tg-sentinel.service /etc/systemd/system/ && sudo systemctl daemon-reload
sudo systemctl enable --now tg-sentinel
~/coding/telegram/tg-notify.sh "✅ sentinel online"
```

3. **Sesuaikan baris `check_logins ...`** dalam skrip mengikut aplikasi (nama container &
   laluan login). Untuk OJS guna mod `admin-only` (fungsi `ojs_user` menyemak peranan dalam DB).

`SEMAKAN:` `systemctl is-active tg-sentinel` → `active`; mesej ujian sampai ke Telegram.
- [ ] 8.0 Bot Telegram OK (atau langkau)

---

## 💾 FASA 9 — Backup (strategi ikut jawapan Q1)

| Q1 (storan) | Strategi yang AI laksanakan |
|---|---|
| **1 cakera sahaja** | ⚠️ JANGAN backup ke cakera yang sama. Tanya pengguna pilihan: cakera luar USB / partition / NAS / awan. Untuk awan: pasang `rclone` atau `restic` (disyorkan — enkripsi + dedup) dan tetapkan cron remote |
| **Cakera kedua** | `DEST=/mnt/backup` (atau laluan cakera itu) — tambah salinan luar jika boleh |

**Skrip asas (lokal):**

```bash
sudo tee /usr/local/sbin/backup-stacks.sh <<'EOF'
#!/bin/bash
set -euo pipefail
STAMP=$(date +%F)
DEST="/var/backups/stacks"        # tukar ikut Q1 (cth /mnt/backup)
mkdir -p "$DEST"
tar czf "$DEST/stacks-$STAMP.tar.gz" /opt/stacks
tar czf "$DEST/home-$STAMP.tar.gz" --exclude='.cache' /home/myuser
[ -d /DATA ] && tar czf "$DEST/data-$STAMP.tar.gz" /DATA
for v in $(docker volume ls -q); do
  docker run --rm -v "$v":/src:ro -v "$DEST":/dest alpine \
    tar czf "/dest/vol-$v-$STAMP.tar.gz" -C /src .
done
find "$DEST" -name '*.tar.gz' -mtime +30 -delete
echo "Backup selesai: $STAMP"
EOF
sudo chmod 700 /usr/local/sbin/backup-stacks.sh
echo '15 3 * * * root /usr/local/sbin/backup-stacks.sh >> /var/log/backup-stacks.log 2>&1' | \
  sudo tee /etc/cron.d/backup-stacks
```

`SEMAKAN:` jalankan skrip sekali secara manual; sahkan fail `.tar.gz` wujud.
> ⚠️ **WAJIB ingatkan pengguna:** uji restore sekali-sekala — backup tanpa ujian restore
> boleh gagal tepat pada masa kritikal.
- [ ] 9.0 Backup OK (strategi: <isi>)

---

## 🖥️ FASA 10 — Remote GUI x11vnc (opsyenal — jika pengguna mahu akses skrin fizikal)

```bash
sudo apt install -y x11vnc
sudo mkdir -p /root/.vnc
sudo x11vnc -storepasswd /root/.vnc/passwd     # ≤8 aksara
sudo x11vnc -auth guess -display :0 -rfbport 5900 -localhost -forever -bg \
  -rfbauth /root/.vnc/passwd
```

Akses dari laptop pengguna: `ssh -L 5900:localhost:5900 user@server` → VNC client → `localhost:5900`.
- [ ] 10.0 Remote GUI OK (atau langkau)

---

## 🧯 Bank ralat (jika jumpa ralat ini → guna penyelesaian)

| Kod | Gejala | Tindakan AI |
|---|---|---|
| ERR-001 | `403 Access denied` pada app selepas banyak login gagal | Ban dalaman app (contoh ICAN: SQLite `banned_ips`). Padam: `docker exec <app> node -e "const db=require('/app/src/db'); db.prepare('DELETE FROM banned_ips').run()"` — atau tunggu tempoh tamat |
| ERR-002 | VNC `password check failed` walau betul | Fail password belum wujud: `sudo mkdir -p /root/.vnc && sudo x11vnc -storepasswd /root/.vnc/passwd` (≤8 aksara) |
| ERR-003 | Terowong VNC: `channel open failed: Connection refused` | x11vnc belum hidup di server — jalankan FASA 10 |
| ERR-004 | `cnijfilter2` gagal: `libcupsimage2` tiada | Debian 13 → `libcupsimage2t64`; install guna `sudo apt install ./paakej.deb`; fallback `--force-depends` |
| ERR-005 | Tailscale: `tailnet policy does not permit you to SSH` | Beritahu pemilik: `sudo tailscale set --ssh=false` atau betulkan ACL |
| ERR-006 | `Could not resolve hostname` untuk SSH | Guna IP terus (LAN/tailnet); hostname hanya resolve via MagicDNS dalam tailnet sama |
| ERR-007 | Laman 502 (Cloudflare) | `journalctl -u cloudflared`; `docker ps` (container hidup?); hostname dalam tunnel = nama servis compose |
| ERR-008 | IP salah di-ban fail2ban | `sudo fail2ban-client set sshd unbanip <IP>` |
| ERR-009 | Dua akaun Tailscale tidak saling nampak | Node sharing (lihat FASA 4) |
| ERR-010 | Bot Telegram senyap | Semak `~/coding/telegram/.env` (chmod 600); `systemctl status tg-sentinel`; `state/sentinel.log`; bot pernah mesej `/start`? |
| ERR-011 | `sudo` diminta kata laluan tetapi pengguna lupa | Cadang: akses console fizikal untuk `passwd` baharu — **jangan** pasang NOPASSWD tanpa kebenaran pengguna |
| ERR-012 | Ralat lain yang tidak dikenali | **BERHENTI** — tunjukkan output penuh kepada pengguna, jangan teka |

---

## 📋 Templat Laporan Akhir (AI wajib hantar kepada pengguna)

```markdown
# ✅ Laporan Setup Server — <hostname>

## Status ringkas
| Fasa | Status | Nota |
|---|---|---|
| 0 Asas sistem | ✅/⚠️ | <ip statik, internet> |
| 1 Pengguna & SSH | ✅ | <pengguna, kaedah login> |
| 2 Hardening | ✅ | <auto-update, auditd, dsb> |
| 3 Firewall & fail2ban | ✅ | <rule aktif> |
| 4 Tailscale | 👤 Pemilik | <rujukan diberikan> |
| 5 Docker | ✅ | <versi, stacks dipasang> |
| 6 Cloudflare Tunnel | 👤 Pemilik | <senarai hostname untuk didaftar> |
| 7 Desktop/printer | ✅/Langkau | <ikut Q2/Q3> |
| 8 Bot Telegram | ✅/Langkau | <jenis notifikasi aktif> |
| 9 Backup | ✅ | <strategi ikut Q1, masa cron> |
| 10 Remote GUI | ✅/Langkau | |

## Butiran untuk pemilik
- Akses: `ssh <user>@<ip>` (kaedah: kunci/kata laluan)
- Aplikasi berjalan: <senarai container + port dalaman>
- Fail penting: <lokasi compose, backup, .env>
- Perlu dilakukan pemilik: <Tailscale? Tunnel? ujian restore? tukar kata laluan?>

## Amaran keselamatan
- <contoh: token pernah dikongsi dalam chat — tukar; jangan commit .env>
```

---

## 📎 Lampiran — Skrip penuh

### Lampiran A — `tg-sentinel.sh` (bot Telegram — untuk FASA 8)

> Simpan di `~/coding/telegram/tg-sentinel.sh`. **Sesuaikan baris `check_logins ...`**
> (nama container, regex laluan login, nama laman) mengikut aplikasi sebenar.

```bash
#!/bin/bash
# tg-sentinel.sh — Telegram monitoring bot
#  1) Successful web logins -> user, time, IP (v4/v6), client host, ISP
#  2) fail2ban bans         -> instant alert + repeat warning (>6) + unban cmd
#  3) Brute force           -> one alert per IP when failed logins exceed 6
#  ALL messages in ONE font (monospace, <pre>).
set -u

DIR="$(cd "$(dirname "$0")" && pwd)"
ENVF="$DIR/.env"
STATE="$DIR/state"
mkdir -p "$STATE"
SEEN="$STATE/seen.log"
NOTIFIED="$STATE/ban-notified.txt"
COUNTS="$STATE/ban-counts.txt"
FAILCOUNT="$STATE/fail-counts.txt"
FAILNOTIFIED="$STATE/fail-notified.txt"
F2BOFF="$STATE/f2b.offset"
LOG="$STATE/sentinel.log"
touch "$SEEN" "$NOTIFIED" "$COUNTS" "$FAILCOUNT" "$FAILNOTIFIED"
[ -f "$F2BOFF" ] || echo 0 > "$F2BOFF"

log_t() { echo "$(date '+%F %T') $*" >> "$LOG"; }

read_env() {
  [ -r "$ENVF" ] || return 1
  T=$(sed -n 's/^TELEGRAM_BOT_TOKEN=//p' "$ENVF" | head -1)
  C=$(sed -n 's/^TELEGRAM_CHAT_ID=//p' "$ENVF" | head -1)
  [ -n "${T:-}" ] && [ -n "${C:-}" ]
}

# Semua mesej dalam SATU font (monospace) — bungkus dalam <pre>
tg() {
  local body A id
  A=$(printf '\046')
  body=$1
  body=${body//&/${A}amp;}
  body=${body//</${A}lt;}
  body=${body//>/${A}gt;}
  local IFS=','
  for id in $C; do
    id="${id// /}"
    [ -n "$id" ] || continue
    curl -sS --retry 2 --retry-connrefused --max-time 15 \
      -X POST "https://api.telegram.org/bot${T}/sendMessage" \
      -d chat_id="$id" -d parse_mode="HTML" \
      --data-urlencode "text=<pre>${body}</pre>" >/dev/null 2>&1
  done
}

ptr() {
  local h
  h=$(dig +short -x "$1" 2>/dev/null | sed 's/\.$//' | head -1)
  echo "${h:--}"
}

addr_lines() {
  local ip="$1" host v4="" v6=""
  host=$(ptr "$ip")
  case "$ip" in *:*) v6="$ip";; *) v4="$ip";; esac
  if [ "$host" != "-" ]; then
    [ -z "$v4" ] && v4=$(dig +short A "$host" 2>/dev/null | head -1)
    [ -z "$v6" ] && v6=$(dig +short AAAA "$host" 2>/dev/null | head -1)
  fi
  echo "IP (IPv4): ${v4:-— (not found)}"
  echo "IP (IPv6): ${v6:-— (not found)}"
}

isp_info() {
  local ip="$1" isp="" cc="" asn="" w j
  if command -v whois >/dev/null 2>&1; then
    w=$(whois "$ip" 2>/dev/null)
    isp=$(echo "$w" | grep -iE '^(org-name|orgname|netname|descr):' | head -1 | sed -E 's/^[^:]+:[[:space:]]*//')
    cc=$(echo "$w"  | grep -iE '^country:'    | head -1 | sed -E 's/^[^:]+:[[:space:]]*//')
    asn=$(echo "$w" | grep -iE '^(origin|originas):' | head -1 | sed -E 's/^[^:]+:[[:space:]]*//')
  fi
  if [ -z "$isp" ]; then
    j=$(curl -s --max-time 5 "http://ip-api.com/json/${ip}?fields=isp,org,country,as" 2>/dev/null)
    if command -v jq >/dev/null 2>&1 && [ -n "$j" ]; then
      isp=$(echo "$j" | jq -r '.org // .isp // empty')
      cc=$(echo "$j"  | jq -r '.country // empty')
      asn=$(echo "$j" | jq -r '.as // empty')
    fi
  fi
  [ -z "$isp" ] && isp="—"
  echo "${isp}${cc:+ · ${cc}}${asn:+ · ${asn}}"
}

to_myt() {
  local iso
  iso=$(echo "$1" | sed -E 's|([0-9]+)/([A-Za-z]+)/([0-9]+):([0-9:]+) ([+-][0-9]{4})|\2 \1 \4 \3 \5|')
  TZ=Asia/Kuala_Lumpur date -d "$iso" '+%d %b %Y, %H:%M:%S MYT' 2>/dev/null || echo "$1"
}

parse_line() {
  awk '{
    ip=$1; ts=""; req=""; status=""; ref=""; ua=""
    if (match($0, /\[[^]]+\]/)) ts=substr($0, RSTART+1, RLENGTH-2)
    if (match($0, /"[^"]+"/)) { req=substr($0, RSTART+1, RLENGTH-2); rest=substr($0, RSTART+RLENGTH) } else rest=""
    if (match(rest, / [0-9][0-9][0-9] /)) status=substr(rest, RSTART+1, 3)
    if (match(rest, /"[^"]*"/)) { ref=substr(rest, RSTART+1, RLENGTH-2); rest2=substr(rest, RSTART+RLENGTH) } else rest2=""
    if (match(rest2, /"[^"]*"/)) ua=substr(rest2, RSTART+1, RLENGTH-2)
    print ip "|" ts "|" req "|" status "|" ref "|" ua
  }'
}

# Nama pengguna OJS + sama ada admin-level (site admin role 1 / journal manager role 16)
ojs_user() {
  local ip="$1" now row uid name adm
  now=$(( $(date +%s) - 300 ))
  row=$(docker exec ojs-db sh -c "mysql -u\"\$MYSQL_USER\" -p\"\$MYSQL_PASSWORD\" \"\$MYSQL_DATABASE\" -N -e \"SELECT CONCAT(s.user_id,':',u.username) FROM sessions s JOIN users u ON u.user_id=s.user_id WHERE s.ip_address='$ip' AND s.user_id IS NOT NULL AND s.last_activity>=$now ORDER BY s.last_activity DESC LIMIT 1\"" 2>/dev/null | head -1)
  [ -z "$row" ] && { echo "|0"; return; }
  uid=${row%%:*}
  name=${row#*:}
  adm=$(docker exec ojs-db sh -c "mysql -u\"\$MYSQL_USER\" -p\"\$MYSQL_PASSWORD\" \"\$MYSQL_DATABASE\" -N -e \"SELECT COUNT(DISTINCT g.role_id) FROM user_user_groups ug JOIN user_groups g ON g.user_group_id=ug.user_group_id WHERE ug.user_id=$uid AND g.role_id IN (1,16)\"" 2>/dev/null | head -1)
  [ -z "$adm" ] && adm=0
  if [ "$adm" -gt 0 ] 2>/dev/null; then echo "$name|1"; else echo "$name|0"; fi
}

# ---------- 1) web logins (success + brute-force counting) ----------
# $4 = "admin-only" (OJS) atau "all"
check_logins() { # $1=container $2=grep-regex $3=site $4=mode
  docker logs --since 25s "$1" 2>/dev/null | grep -E "$2" | parse_line |
  while IFS='|' read -r ip ts req status ref ua; do
    ip=${ip#::ffff:}
    case "$status" in 30*|200|401|403|429) ;; *) continue ;; esac
    local hash host
    hash=$(printf '%s' "$ip|$ts|$req|$status" | md5sum | cut -d' ' -f1)
    grep -qxF "$hash" "$SEEN" && continue
    echo "$hash" >> "$SEEN"
    host=$(ptr "$ip"); ua=${ua:0:80}

    case "$status" in
    30*)
      local uname="" userline=""
      if [ "${4:-all}" = "admin-only" ]; then
        local info
        info=$(ojs_user "$ip")
        uname=${info%%|*}
        if [ "${info##*|}" != "1" ]; then
          log_t "LOGIN-SKIP (non-admin) site=$3 ip=$ip user=${uname:-?}"
          continue
        fi
      fi
      [ -n "$uname" ] && userline="User: $uname"
      log_t "LOGIN site=$3 ip=$ip user=${uname:-?} status=$status"
      tg "🔐 SUCCESSFUL LOGIN
Site: $3
$userline
$(addr_lines "$ip")
Client host: $host
ISP: $(isp_info "$ip")
Referrer: ${ref:--}
Time: $(to_myt "$ts")
Request: $req
Device: ${ua:--}"
      ;;
    *)
      local fcnt
      fcnt=$(grep -cFx "$ip" "$FAILCOUNT" 2>/dev/null || true)
      fcnt=${fcnt:-0}
      [ -z "$fcnt" ] && fcnt=0
      fcnt=$((fcnt + 1))
      echo "$ip" >> "$FAILCOUNT"
      log_t "LOGIN-FAIL site=$3 ip=$ip count=$fcnt"
      if [ "$fcnt" -gt 6 ] && ! grep -qxF "$ip" "$FAILNOTIFIED"; then
        echo "$ip" >> "$FAILNOTIFIED"
        tg "🚨 BRUTE FORCE — $fcnt FAILED ATTEMPTS
Site: $3
$(addr_lines "$ip")
Client host: $host
ISP: $(isp_info "$ip")
Failed attempts (total): $fcnt — limit 6 exceeded
Last request: $req
Time: $(to_myt "$ts")

Suggestion — block now:
sudo ufw deny from $ip"
      fi
      ;;
    esac
  done
}

# ---------- 2) fail2ban: instant alerts + repeat warning ----------
check_bans() {
  local f=/var/log/fail2ban.log
  [ -f "$f" ] || return 0
  local off size new
  off=$(cat "$F2BOFF" 2>/dev/null || echo 0)
  size=$(stat -c%s "$f" 2>/dev/null || echo 0)
  [ "$size" -lt "$off" ] && off=0
  new=$(tail -c +$((off + 1)) "$f" 2>/dev/null)
  echo "$size" > "$F2BOFF"
  [ -z "$new" ] && return 0

  echo "$new" | grep -oP '^\S+ \S+.*Ban \K[0-9a-fA-F:.]+$' | while read -r ip; do
    ip=${ip#::ffff:}
    local count jail host last
    count=$(grep -cFx "$ip" "$COUNTS" 2>/dev/null || true)
    count=${count:-0}
    [ -z "$count" ] && count=0
    count=$((count + 1))
    echo "$ip" >> "$COUNTS"
    jail=$(echo "$new" | grep "Ban $ip" | tail -1 | grep -oP 'NOTICE\s+\[\K[^]]+' | head -1)
    jail=${jail:-sshd}
    host=$(ptr "$ip")
    last=$(date '+%d %b %Y, %H:%M:%S MYT')

    log_t "BAN ip=$ip jail=${jail:-sshd} count=$count"

    tg "🛡 IP BANNED — fail2ban
Jail: ${jail:-sshd}
$(addr_lines "$ip")
Client host: $host
ISP: $(isp_info "$ip")
Times banned so far: $count
Time: $last

To unban:
sudo fail2ban-client set ${jail:-sshd} unbanip $ip"

    if [ "$count" -gt 6 ] && ! grep -qxF "$ip" "$NOTIFIED"; then
      echo "$ip" >> "$NOTIFIED"
      tg "🚨 REPEAT OFFENDER — BANNED $count TIMES
$(addr_lines "$ip")
Client host: $host
ISP: $(isp_info "$ip")
Total bans: $count (limit 6 exceeded)
System: fail2ban
Last ban: $last
Consider: permanent block in firewall

To unban:
sudo fail2ban-client set ${jail:-sshd} unbanip $ip
sudo fail2ban-client set recidive unbanip $ip"
    fi
  done
}

# ---------- main loop ----------
log_t "sentinel started"
while true; do
  if ! read_env; then
    log_t "waiting for .env (token/chat id)"
    sleep 60
    continue
  fi
  # --- SESUAIKAN MENGIKUT APLIKASI SEBENAR ---
  check_logins "ojs-app"       'POST [^"]*login/signIn' "ojs.example.com" "admin-only"
  check_logins "ican-padlet-1" 'POST /admin/login'      "ican.example.com" "all"
  check_bans
  [ "$(wc -l < "$SEEN")" -gt 1000 ] && tail -500 "$SEEN" > "$SEEN.tmp" && mv "$SEEN.tmp" "$SEEN"
  sleep 20
done
```

### Lampiran B — `tg-notify.sh` + servis systemd

`tg-notify.sh` (helper — `./tg-notify.sh "teks"`):

```bash
#!/bin/bash
set -u
[ "$#" -ge 1 ] || exit 0
DIR="$(cd "$(dirname "$0")" && pwd)"
E="$DIR/.env"
[ -r "$E" ] || exit 0
T=$(sed -n 's/^TELEGRAM_BOT_TOKEN=//p' "$E" | head -1)
C=$(sed -n 's/^TELEGRAM_CHAT_ID=//p' "$E" | head -1)
[ -n "${T:-}" ] && [ -n "${C:-}" ] || exit 0
IFS=','
for id in $C; do
  id="${id// /}"
  [ -n "$id" ] || continue
  curl -sS --retry 2 --retry-connrefused --max-time 15 \
    -X POST "https://api.telegram.org/bot${T}/sendMessage" \
    -d chat_id="$id" -d parse_mode="HTML" \
    --data-urlencode "text=$1" >/dev/null 2>&1
done
exit 0
```

`/etc/systemd/system/tg-sentinel.service` (tukar `/home/myuser` ikut pengguna sebenar):

```ini
[Unit]
Description=Telegram sentinel - web login and fail2ban alerts
After=network-online.target docker.service fail2ban.service
Wants=network-online.target

[Service]
Type=simple
User=root
ExecStart=/home/myuser/coding/telegram/tg-sentinel.sh
Restart=always
RestartSec=15

[Install]
WantedBy=multi-user.target
```

### Lampiran C — `docker-ufw-guard` (opsyenal — pelindung port Docker)

```bash
# /etc/docker-ufw-guard.conf — senarai port dibenarkan (kosong = blok semua dari internet)
ALLOWED_TCP=""
ALLOWED_UDP=""

# /usr/local/sbin/docker-ufw-guard.sh
#!/bin/sh
set -u
. /etc/docker-ufw-guard.conf
EXT_IF="$(ip route get 1.1.1.1 | awk '{for(i=1;i<NF;i++) if($i=="dev") print $(i+1); exit}')"
TCP_LIST=$(echo "$ALLOWED_TCP" | xargs | tr ' ' ',')
UDP_LIST=$(echo "$ALLOWED_UDP" | xargs | tr ' ' ',')
iptables -N DOCKER-USER 2>/dev/null
iptables -F DOCKER-USER
if [ -n "$TCP_LIST" ]; then
  iptables -A DOCKER-USER -i "$EXT_IF" -p tcp -m multiport ! --dports "$TCP_LIST" -j DROP
else
  iptables -A DOCKER-USER -i "$EXT_IF" -p tcp -j DROP
fi
if [ -n "$UDP_LIST" ]; then
  iptables -A DOCKER-USER -i "$EXT_IF" -p udp -m multiport ! --dports "$UDP_LIST" -j DROP
else
  iptables -A DOCKER-USER -i "$EXT_IF" -p udp -j DROP
fi
iptables -A DOCKER-USER -j RETURN
```

---

*Runbook ini disusun daripada konfigurasi sebenar yang telah dilaksanakan & diuji.
AI mesti mengisi pembolehubah daripada temu bual, melaksanakan fasa dengan pengesahan,
dan menyerahkan Templat Laporan Akhir kepada pengguna.*
