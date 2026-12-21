# 🖥️ Playbook Setup Server Debian 13 — Lengkap

> Panduan langkah demi langkah untuk menyiapkan server **Debian 13 (Trixie)** daripada sifar:
> keselamatan, firewall, Tailscale, web hosting melalui **Cloudflare Tunnel**, desktop + printing,
> bot pemantau **Telegram**, dan backup — berdasarkan konfigurasi sebenar yang telah diuji.
>
> **Untuk siapa:** sesiapa yang perlu setup server baharu (ulang proses yang sama dengan mudah).
> **Kebenaran:** ikut turutan fasa; setiap fasa ada ujian pengesahan sebelum teruskan.

---

## 📑 Kandungan

- [Prasyarat & maklumat yang perlu dikumpul](#-prasyarat--maklumat-yang-perlu-dikumpul)
- [Pembolehubah](#-pembolehubah)
- [FASA 0 — Asas sistem](#-fasa-0--asas-sistem)
- [FASA 1 — Pengguna & SSH](#-fasa-1--pengguna--ssh)
- [FASA 2 — Hardening sistem](#-fasa-2--hardening-sistem)
- [FASA 3 — Firewall & fail2ban](#-fasa-3--firewall--fail2ban)
- [FASA 4 — Tailscale (pentadbiran)](#-fasa-4--tailscale-pentadbiran)
- [FASA 5 — Docker & Compose](#-fasa-5--docker--compose)
- [FASA 6 — Web hosting (Cloudflare Tunnel)](#-fasa-6--web-hosting-cloudflare-tunnel)
- [FASA 7 — Desktop & printing (opsyenal)](#-fasa-7--desktop--printing-opsyenal)
- [FASA 8 — Bot Telegram pemantau (opsyenal)](#-fasa-8--bot-telegram-pemantau-opsyenal)
- [FASA 9 — Backup automatik](#-fasa-9--backup-automatik)
- [FASA 10 — Remote GUI (x11vnc, opsyenal)](#-fasa-10--remote-gui-x11vnc-opsyenal)
- [Troubleshooting (ERR)](#-troubleshooting-err)
- [Checklist akhir](#-checklist-akhir)
- [Lampiran — Skrip penuh](#-lampiran--skrip-penuh)

---

## ✅ Prasyarat & maklumat yang perlu dikumpul

| Perkara | Contoh | Nota |
|---|---|---|
| Akses awal | root / sudo via console | Untuk fasa pertama |
| Domain | `example.com` | Diurus DNS-nya di **Cloudflare** |
| Akaun Cloudflare | login dashboard | Untuk cipta **Tunnel** (FASA 6) |
| SSH public key | `ssh-ed25519 AAAA... laptop` | Client pentadbir |
| Subnet LAN | `192.168.0.0/24` | Untuk rule firewall SSH |
| IP statik server | `192.168.0.68/24` | Pilih IP yang tiada konflik (atau buat DHCP reservation di router) |
| (Opsyenal) Telegram bot | token + chat ID | Untuk notifikasi (FASA 8) |

---

## ❓ Soalan WAJIB tanya kepada klien (sebelum mula!)

> Playbook ini (terutamanya jika dijalankan oleh **AI/pembantu**) **wajib bertanya dahulu** —
> jawapan menentukan konfigurasi yang dipasang:

| # | Soalan | Kesan pada setup |
|---|---|---|
| 1 | **Berapa storan/cakera untuk backup?** Ada cakera kedua, atau **1 cakera sahaja?** | **1 cakera sahaja** → backup jangan disimpan pada cakera yang sama! Gunakan cakera luar USB / partition berasingan / NAS / awan (`rclone`/`restic`) — lihat **FASA 9** |
| 2 | **Nak guna GUI?** Adakah server ini akan digunakan sebagai **PC klien** juga (menaip, printing)? | **Ya** → pasang desktop + **driver printer** (FASA 7). **Tidak** → kekal headless (lebih ringan & selamat) |
| 3 | **Printer jenis apa?** Sambungan USB/WiFi, jenama & model? | Tentukan driver: HP → `hplip`; Canon → `cnijfilter2` (nota khas Debian 13); lain → `printer-driver-all` |
| 4 | Apa **aplikasi/laman** yang perlu di-host? | Tentukan container & hostname tunnel (FASA 6) |
| 5 | Siapa yang akses, dari mana? (LAN / luar rumah) | Tentukan keperluan Tailscale & rule firewall |

> **Nota peranan:** bahagian **Tailscale (FASA 4)** dan **Cloudflare Tunnel (FASA 6)** —
> **dilakukan sendiri oleh pentadbir** (pemilik playbook ini). Seksyen tersebut adalah
> **panduan rujukan sahaja** untuk difahami oleh AI/pembantu, bukan untuk dilaksanakan
> secara automatik tanpa pengawasan.

---

## 🧩 Pembolehubah

Gantikan nilai di bawah sebelum menjalankan arahan:

```bash
export USERNAME="myuser"            # pengguna pentadbir (boleh tukar ikut keperluan)
export HOSTNAME="myserver"         # nama host server
export DOMAIN="example.com"        # domain utama
export LAN_CIDR="192.168.0.0/24"   # subnet LAN
export TZ_NAME="Asia/Kuala_Lumpur" # zon masa
```

---

## 🟢 FASA 0 — Asas sistem

### 0.1 IP statik + ujian internet (GATE — mesti lulus sebelum teruskan)

```bash
# Kenal pasti antara muka (contoh: enp129s0 kabel / wlp130s0 wifi)
ip -br addr

# NetworkManager (desktop):
nmcli con mod "nama-sambungan" ipv4.method manual \
  ipv4.addresses 192.168.0.68/24 ipv4.gateway 192.168.0.1 ipv4.dns "1.1.1.1 8.8.8.8"
nmcli device reapply <antaramuka>

# systemd-networkd (server): tulis /etc/systemd/network/10-static.network
# [Match] Name=<antaramuka>
# [Network] Address=192.168.0.68/24 Gateway=192.168.0.1 DNS=1.1.1.1 8.8.8.8
sudo systemctl restart systemd-networkd

ping -c 4 8.8.8.8        # WAJIB 0% packet loss
```

### 0.2 Hostname, masa & kemas kini

```bash
sudo hostnamectl set-hostname "$HOSTNAME"
sudo timedatectl set-timezone "$TZ_NAME"
sudo apt update && sudo apt full-upgrade -y
```

### 0.3 Pemasangan pakej asas

```bash
sudo apt install -y sudo curl wget gnupg ca-certificates lsb-release apt-transport-https \
  git jq unzip vim htop tmux tree rsync openssl acl coreutils bash-completion logrotate \
  dnsutils net-tools nftables chrony lsof ncdu mtr-tiny

# Keselamatan & audit
sudo apt install -y ufw fail2ban unattended-upgrades needrestart auditd audispd-plugins \
  etckeeper smartmontools apparmor apparmor-utils libpam-pwquality molly-guard shellcheck
```

---

## 👤 FASA 1 — Pengguna & SSH

### 1.1 Cipta pengguna

```bash
# Pengguna utama (ada sudo — password diperlukan untuk sudo)
sudo useradd -m -s /bin/bash -G sudo "$USERNAME"
sudo passwd "$USERNAME"           # password KUKUH (untuk sudo)

# Kunci SSH
sudo install -d -m 700 -o "$USERNAME" -g "$USERNAME" /home/$USERNAME/.ssh
echo "ssh-ed25519 AAAA...GANTI-DENGAN-PUBLIC-KEY laptop" | \
  sudo tee /home/$USERNAME/.ssh/authorized_keys
sudo chmod 600 /home/$USERNAME/.ssh/authorized_keys
sudo chown "$USERNAME:$USERNAME" /home/$USERNAME/.ssh/authorized_keys
```

> ⚠️ **Jangan `passwd -l` pada pengguna yang guna sudo** — ia merosakkan sudo (sudo perlu password).
> Password SSH boleh dimatikan dalam `sshd_config` supaya password itu hanya untuk sudo sahaja.

### 1.2 Sudo yang selamat

```bash
echo 'Defaults env_reset,timestamp_timeout=15,use_pty,logfile="/var/log/sudo.log"' | \
  sudo tee /etc/sudoers.d/99-hardening
sudo chmod 440 /etc/sudoers.d/99-hardening
sudo visudo -c
```

### 1.3 (Opsyenal) Hardening SSH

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

> Uji login dengan kunci dari terminal **kedua** sebelum menutup sesi sedia ada!
> (Boleh abaikan fasa ini jika mahu kekalkan login password — tetapi pastikan fail2ban aktif.)

---

## 🛡️ FASA 2 — Hardening sistem

### 2.1 Auto security update (tanpa auto-reboot)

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

### 2.2 Sysctl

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

### 2.3 Umask, journald, auditd, etckeeper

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

# Audit trail — jejak perubahan fail kritikal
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

# Versi-control /etc (git)
git config --global user.email "root@$(hostname)"
git config --global user.name "root"
sudo etckeeper init && sudo etckeeper commit "Baseline"
```

### 2.4 ⚠️ Jangan biar mesin tidur (untuk server 24/7)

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

---

## 🔥 FASA 3 — Firewall & fail2ban

### 3.1 UFW — default deny

```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow from "$LAN_CIDR" to any port 22 proto tcp comment 'SSH LAN'
sudo ufw allow from 100.64.0.0/10 to any port 22 proto tcp comment 'SSH Tailscale'
sudo ufw logging low
sudo ufw --force enable
sudo ufw status verbose
```

> 💡 **Polisi port:** dengan Cloudflare Tunnel (FASA 6), **tiada port web langsung dibuka**.
> Jika ada container yang terpaksa publish port: `sudo ufw allow <port>` + tambah dalam
> `/etc/docker-ufw-guard.conf` (lihat lampiran) supaya senarai sentiasa selari.

### 3.2 fail2ban

```bash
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
fail2ban-client status sshd
```

> Tips: `fail2ban-client set <jail> unbanip <IP>` untuk buang ban; `banip` untuk ban manual.

---

## 🌐 FASA 4 — Tailscale (pentadbiran)

> ⚠️ **Rujukan sahaja** — bahagian ini **dilakukan sendiri oleh pentadbir** (bukan oleh AI/pembantu).

```bash
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up --hostname="$HOSTNAME"     # ikut URL yang dipaparkan
tailscale status && tailscale ip -4
```

**Konfigurasi penting (admin console):**
- [ ] **Disable key expiry** untuk node ini (elak terputus bila key tamat)
- [ ] Akses pentadbiran melalui tailnet sahaja (SSH dihadkan oleh firewall)

**Jika guna 2 akaun Tailscale (contoh: server akaun A, laptop akaun B):**
- Satu device = satu tailnet aktif. Untuk capai merentas akaun → **node sharing**:
  akaun pemilik node → Machines → ⋯ → *Share this device...* → masukkan email akaun kedua → **Accept**
  (atau `tailscale status` akan tunjuk node tersebut).
- Jika mesej *"tailnet policy does not permit you to SSH"*: guna `sudo tailscale set --ssh=false`
  supaya SSH biasa (sshd + kunci) yang melayan, atau betulkan ACL `ssh` dalam admin console.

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
sudo usermod -aG docker "$USERNAME"     # (berhati-hati: kumpulan docker = akses root)
```

---

## 🌍 FASA 6 — Web hosting (Cloudflare Tunnel)

> ⚠️ **Rujukan sahaja** — bahagian ini **dilakukan sendiri oleh pentadbir** (bukan oleh AI/pembantu).

> Sesuai untuk **server rumah / CGNAT**: tiada IP awam diperlukan, tiada port terbuka.
> Aliran: `Internet → Cloudflare → cloudflared → container` (rangkaian Docker `web`).

### 6.1 Cipta tunnel (dashboard Cloudflare)

1. [one.dash.cloudflare.com](https://one.dash.cloudflare.com) → **Networks → Tunnels → Create a tunnel**
2. Pilih **Cloudflared**, namakan (contoh: `myserver`), environment **Docker** → salin **token** (RAHSIA!)
3. **Public Hostnames** → tambah setiap laman:

   | Hostname | Service |
   |---|---|
   | `example.com` | `http://web:80` |
   | `app.example.com` | `http://app:3000` |

   (DNS CNAME dicipta automatik)

> ⚠️ Public Hostnames = **website publik SAHAJA**. Panel admin → akses melalui Tailscale/LAN sahaja.

### 6.2 Jalankan cloudflared (di host — ringkas & mudah dijaga)

```bash
curl -fsSL https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64.deb \
  -o /tmp/cloudflared.deb && sudo apt install -y /tmp/cloudflared.deb
echo "TOKEN-RAHSIA-DARI-DASHBOARD" | sudo tee /etc/cloudflared/token >/dev/null
sudo chmod 600 /etc/cloudflared/token
sudo cloudflared service install --token "$(sudo cat /etc/cloudflared/token)"
sudo systemctl enable --now cloudflared
sudo journalctl -u cloudflared -f     # patut: "Registered tunnel connection"
```

*(Alternatif: jalankan sebagai container `cloudflare/cloudflared` dalam rangkaian `web` — lihat laman rasmi.)*

### 6.3 Contoh aplikasi dalam container

```yaml
# /opt/stacks/web/docker-compose.yml
services:
  web:
    image: nginx:alpine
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

**Peraturan keselamatan container:**
- Tiada `ports:` (kecuali benar-benar perlu — daftar dalam firewall)
- `cap_drop: ALL`, `no-new-privileges`, `read_only` + `tmpfs`
- Imej tag tetap (bukan `latest` untuk produksi), had memori/CPU
- Jangan mount `/var/run/docker.sock` ke dalam container yang tak dipercayai

**Tambahan aplikasi baharu:** tambah service dalam compose + tambah hostname dalam tunnel.

---

## 🖥️ FASA 7 — Desktop & printing (opsyenal)

> Hanya dilakukan **jika klien memilih GUI** (soalan #2 — server digunakan sebagai PC klien).
> Jika ya, teruskan juga dengan **pemasangan driver printer** mengikut jenis/jenama (soalan #3).

```bash
# Desktop ringan + aplikasi kerja
sudo apt install -y task-xfce-desktop xfce4-goodies light-locker \
  libreoffice-writer libreoffice-calc libreoffice-gtk3 evince simple-scan \
  fonts-liberation fonts-dejavu
sudo systemctl set-default graphical.target

# Printing (contoh: printer USB terus ke mesin)
sudo apt install -y cups cups-client printer-driver-all foomatic-db hplip
sudo systemctl enable --now cups
# Tambah printer: Settings → Printers (atau http://localhost:631) → Add Printer
```

**Nota printer Canon (cnijfilter2):**
- Pakej lama perlukan `libcupsimage2` — di Debian 13 namanya `libcupsimage2t64`.
- Install guna `sudo apt install ./packages/cnijfilter2_*.deb` (bukan `dpkg` terus) supaya
  dependency diselesaikan automatik; fallback: `sudo dpkg -i --force-depends ...`
- `scangearmp2` = pemacu **scanner** (bukan printer) — pasang berasingan jika perlu.

---

## 🤖 FASA 8 — Bot Telegram pemantau (opsyenal)

Bot pemantau yang telah diuji — hantar notifikasi ke Telegram (satu font monospace):

| Notifikasi | Bila |
|---|---|
| 🔐 SUCCESSFUL LOGIN | Setiap login berjaya (app web) — **User, IP v4/v6, client host, ISP, masa** |
| 🛡 IP BANNED | Setiap ban fail2ban (on the spot) + **arahan unban siap guna** |
| 🚨 REPEAT OFFENDER | IP di-ban **> 6 kali** + arahan unban |
| 🚨 BRUTE FORCE | IP gagal login **> 6 kali** + cadangan `sudo ufw deny` |

### 8.1 Sediakan bot

1. Telegram → **@BotFather** → `/newbot` → dapat **TOKEN**
2. **@userinfobot** → `/start` → dapat **CHAT ID** (atau guna ID group — hantar mesej dalam group, kemudian semak `getUpdates`)
3. Hantar `/start` pada bot supaya ia boleh membalas

### 8.2 Pasang (folder projek)

```bash
mkdir -p ~/coding/telegram/state
# Salin skrip daripada LAMPIRAN A ke ~/coding/telegram/ :
#   tg-sentinel.sh (otak bot)   tg-notify.sh (helper manual)
chmod 750 ~/coding/telegram/*.sh

# Fail rahsia — JANGAN commit ke git!
cat > ~/coding/telegram/.env <<'EOF'
TELEGRAM_BOT_TOKEN=<token>
TELEGRAM_CHAT_ID=<chat-id>          # boleh berbilang: -100xxx,-514xxx
EOF
chmod 600 ~/coding/telegram/.env

# Servis systemd (LAMPIRAN B)
sudo cp tg-sentinel.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now tg-sentinel
~/coding/telegram/tg-notify.sh "✅ sentinel online"
```

**Cara kerja:** setiap ~20 saat, bot membaca `docker logs` container app (padanan laluan login)
dan `/var/log/fail2ban.log`. Login berjaya dikesan melalui status `30x`; login gagal dikira
(hanya amaran bila > 6). Untuk OJS, bot menyemak **peranan pengguna dalam DB** (site admin /
journal manager sahaja dinotifikasi). Debug: `journalctl -u tg-sentinel`, log `state/sentinel.log`.

---

## 💾 FASA 9 — Backup automatik

> **Ikut jawapan klien (Soalan #1 — berapa cakera?):**
>
> | Keadaan storan | Strategi backup |
> |---|---|
> | **1 cakera sahaja** ⚠️ | **JANGAN** simpan backup pada cakera yang sama! Pilih: **cakera luar USB** (pasang, auto-mount, tetapkan `DEST=/mnt/backup`), **partition berasingan**, **NAS/rangkaian**, atau **awan** (`rclone` ke Google Drive/S3, atau `restic` — disyorkan, menyokong enkripsi + dedup) |
> | **Cakera kedua / lebih** | Tetapkan `DEST` ke cakera tersebut (contoh `/mnt/backup`) — tetap lebih selamat tambah salinan luar juga |
>
> Walau apa pun pilihan: **backup yang tidak diuji restore = backup yang tidak wujud**.

```bash
sudo tee /usr/local/sbin/backup-stacks.sh <<'EOF'
#!/bin/bash
set -euo pipefail
STAMP=$(date +%F)
DEST="/var/backups/stacks"
mkdir -p "$DEST"
trap 'echo "BACKUP FAILED $STAMP" >&2' ERR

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

> ⚠️ **Backup yang tidak diuji restore = backup yang tidak wujud.** Uji restore sekali-sekala!
> Untuk keselamatan lanjut, salin juga ke storan luar (rsync/restic).

---

## 🖥️ FASA 10 — Remote GUI (x11vnc, opsyenal)

Untuk melihat/mengawal **skrin fizikal** server dari jauh (contoh: membantu pengguna di lokasi):

```bash
sudo apt install -y x11vnc
sudo mkdir -p /root/.vnc
sudo x11vnc -storepasswd /root/.vnc/passwd     # kata laluan VNC
sudo x11vnc -auth guess -display :0 -rfbport 5900 -localhost -forever -bg \
  -rfbauth /root/.vnc/passwd
```

Dari laptop (terowong SSH — tiada port baharu dibuka):

```bash
ssh -L 5900:localhost:5900 user@server
# Buka Remmina/TigerVNC → localhost:5900
```

> `-localhost` = hanya boleh diakses melalui terowong SSH (selamat). Jika `-auth guess` gagal
> (tiada sesi login aktif), jalankan dengan `-auth /var/run/lightdm/root/:0` sebagai root.

---

## 🧯 Troubleshooting (ERR)

| ERR | Gejala | Penyelesaian |
|---|---|---|
| ERR-001 | `403 Access denied` pada app selepas banyak login gagal | Ban dalaman app (contoh ICAN: SQLite `banned_ips`). Padam: `docker exec <app> node -e "const db=require('/app/src/db'); db.prepare('DELETE FROM banned_ips').run()"` — atau tunggu tempoh tamat |
| ERR-002 | `password check failed` pada VNC walau password betul | Fail password belum wujud/salah fail: `sudo mkdir -p /root/.vnc && sudo x11vnc -storepasswd /root/.vnc/passwd` (guna ≤8 aksara) |
| ERR-003 | `channel open failed: Connection refused` pada terowong VNC | x11vnc belum berjalan di server — hidupkan (FASA 10) |
| ERR-004 | Install `cnijfilter2` gagal (`libcupsimage2` tiada) | Debian 13 guna `libcupsimage2t64`; install guna `sudo apt install ./paakej.deb` |
| ERR-005 | `tailnet policy does not permit you to SSH` | `sudo tailscale set --ssh=false` (guna sshd biasa) atau betulkan ACL `ssh` admin console |
| ERR-006 | `ssh myuser@hostname` — `Could not resolve hostname` | Guna IP terus (LAN/tailnet); hostname hanya resolve via MagicDNS dalam tailnet sama |
| ERR-007 | Website 502 dari Cloudflare | `journalctl -u cloudflared`; `docker ps` (container hidup?); Service dalam Public Hostname = nama servis compose |
| ERR-008 | IP tersalah di-ban fail2ban | `sudo fail2ban-client set sshd unbanip <IP>` |
| ERR-009 | Kekeliruan 2 akaun Tailscale | Node sharing: akaun pemilik → Machines → ⋯ → *Share this device...* → email akaun kedua → Accept |
| ERR-010 | Notifikasi Telegram senyap | Semak `~/coding/telegram/.env` (chmod 600); `systemctl status tg-sentinel`; `state/sentinel.log`; bot pernah mesej `/start`? |

---

## ✅ Checklist akhir

- [ ] IP statik OK, `ping 8.8.8.8` 0% loss
- [ ] Pengguna + kunci SSH berfungsi; sudo perlukan password
- [ ] Auto-update, auditd, etckeeper aktif
- [ ] UFW default-deny; SSH dari LAN + Tailscale sahaja; **tiada port web terbuka**
- [ ] fail2ban aktif (sshd + recidive)
- [ ] Tailscale aktif, key expiry dimatikan
- [ ] Cloudflare Tunnel aktif; semua domain hidup (`curl -sI https://...`)
- [ ] Container: `cap_drop`, `no-new-privileges`, tiada port terdedah (`docker ps` lajur Ports kosong)
- [ ] Bot Telegram hantar ujian (jika dipasang)
- [ ] Backup berjalan + **satu ujian restore** telah dilakukan
- [ ] Reboot sekali → semua hidup balik (docker, cloudflared, tailscaled, tg-sentinel)
- [ ] Rahsia (token, password) tidak di-commit ke git

---

## 📎 Lampiran — Skrip penuh

### Lampiran A — `tg-sentinel.sh` (otak bot Telegram)

> Simpan di `~/coding/telegram/tg-sentinel.sh`. Sesuaikan nama container & laluan login
> pada baris `check_logins ...` di bawah mengikut aplikasi anda.

```bash
#!/bin/bash
# ============================================================
#  tg-sentinel.sh — Telegram monitoring bot
#  1) Successful web logins -> user, time, IP (v4/v6), client host, ISP
#  2) fail2ban bans         -> instant alert + repeat warning (>6) + unban cmd
#  3) Brute force           -> one alert per IP when failed logins exceed 6
#  ALL messages in ONE font (monospace, <pre>).
# ============================================================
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
  A=$(printf '\046')   # aksara &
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

# Kedua-dua alamat (IPv4 + IPv6) dalam satu mesej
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

# ISP / organisasi pemilik IP (whois terus ke RIR; fallback ip-api.com)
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

# parse combined log line -> ip|time|request|status|referrer|ua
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
      # Login gagal — kiraan sahaja; notifikasi HANYA bila melebihi 6 kali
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
  # --- SESUAIKAN BARIS DI BAWAH IKUT APLIKASI ANDA ---
  check_logins "ojs-app"       'POST [^"]*login/signIn' "ojs.example.com" "admin-only"
  check_logins "ican-padlet-1" 'POST /admin/login'      "ican.example.com" "all"
  check_bans
  [ "$(wc -l < "$SEEN")" -gt 1000 ] && tail -500 "$SEEN" > "$SEEN.tmp" && mv "$SEEN.tmp" "$SEEN"
  sleep 20
done
```

### Lampiran B — `tg-notify.sh` + servis systemd

`tg-notify.sh` (helper hantar mesej manual — `./tg-notify.sh "teks"`):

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

`/etc/systemd/system/tg-sentinel.service`:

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

### Lampiran C — `docker-ufw-guard` (opsyenal, pelindung port Docker)

```bash
# /etc/docker-ufw-guard.conf — senarai port yang dibenarkan (kosong = blok semua dari internet)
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

## 📌 Nota keselamatan am

1. **Token/kata laluan = rahsia** — simpan dalam fail `chmod 600`, jangan commit ke git.
   Jika tertiris → regenerate serta-merta.
2. **Panel admin / dashboard** → akses melalui Tailscale/LAN sahaja, **jangan** publish ke internet.
3. Sentiasa **uji restore backup** — backup tanpa ujian restore boleh gagal tepat pada masa kritikal.
4. Selepas selesai setup: tukar kata laluan yang digunakan semasa pemasangan.
5. Semak `journalctl -p err` dan log secara berkala; guna `etckeeper commit` setiap kali ubah `/etc`.

---

*Playbook ini dijana daripada konfigurasi sebenar yang telah dilaksanakan & diuji. Sesuaikan
nilai (nama, domain, container) mengikut persekitaran anda.*
