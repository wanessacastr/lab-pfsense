#!/usr/bin/env bash
# =====================================================================
#  setup-lab.sh  |  Cenario 02 (pfSense) - Servidor Ubuntu
#  Instala Apache + SSL autoassinado, publica a pagina LAB-NET,
#  faz o build web do Kira e serve o instalador do Supermium p/ os XPs.
#  Uso:  sudo bash setup-lab.sh
# =====================================================================
set -uo pipefail

IP_SRV="192.168.10.10"
IP_FW="192.168.10.1"
KIRA_REPO="https://github.com/wanessacastr/kira-platform.git"
KIRA_DIR="/opt/kira-platform"
LOG="/var/log/setup-lab.log"

ok()   { echo -e "\e[32m[OK]\e[0m $*"; }
info() { echo -e "\e[36m[..]\e[0m $*"; }
warn() { echo -e "\e[33m[!!]\e[0m $*"; }

[ "$(id -u)" -eq 0 ] || { echo "Rode com sudo: sudo bash $0"; exit 1; }
exec > >(tee -a "$LOG") 2>&1

# ---------------------------------------------------------------------
info "1/7 Pacotes (apache2, openssl, git, curl)"
apt-get update -y
DEBIAN_FRONTEND=noninteractive apt-get install -y apache2 openssl git curl ca-certificates unzip
ok "Pacotes instalados"

# ---------------------------------------------------------------------
info "2/7 Certificado autoassinado (web.lab.local + kira.lab.local)"
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/ssl/private/lab.key -out /etc/ssl/certs/lab.crt \
  -subj "/C=BR/ST=GO/L=Goiania/O=SENAI FATESG/CN=web.lab.local" \
  -addext "subjectAltName=DNS:web.lab.local,DNS:kira.lab.local,IP:${IP_SRV}"
chmod 600 /etc/ssl/private/lab.key
a2enmod ssl headers rewrite >/dev/null
ok "Certificado em /etc/ssl/certs/lab.crt"

# ---------------------------------------------------------------------
info "3/7 Pagina LAB-NET em /var/www/lab"
mkdir -p /var/www/lab/downloads
cat > /var/www/lab/index.html <<'HTMLEOF'
<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">
<html xmlns="http://www.w3.org/1999/xhtml" lang="pt-BR">
<head>
<meta http-equiv="Content-Type" content="text/html; charset=utf-8" />
<meta http-equiv="X-UA-Compatible" content="IE=edge" />
<title>LAB-NET | Cenário 02 - pfSense</title>
<style type="text/css">
  /* CSS compatível com IE8 (Windows XP): sem flex/grid/variáveis */
  body { margin:0; padding:0; background:#0b1220; color:#d7e0ee; font-family:Verdana, Tahoma, Arial, sans-serif; font-size:13px; }
  a { color:#5ee0b0; }
  #topo { background:#0f1a2e; border-bottom:3px solid #1fb889; }
  .wrap { width:920px; margin:0 auto; }
  #topo .wrap { padding:18px 0; }
  .logo { font-family:"Courier New", monospace; font-size:26px; font-weight:bold; color:#1fb889; }
  .logo span { color:#ffffff; }
  .sub { color:#8a9bb5; font-size:12px; margin-top:4px; }
  #status { float:right; margin-top:6px; text-align:right; font-family:"Courier New", monospace; font-size:12px; color:#8a9bb5; }
  .on { color:#1fb889; font-weight:bold; }
  #hero { padding:36px 0 26px 0; }
  h1 { font-size:30px; margin:0 0 10px 0; color:#ffffff; font-weight:normal; }
  h1 b { color:#1fb889; }
  .lead { font-size:15px; color:#a9b8cf; line-height:22px; width:700px; }
  h2 { font-size:16px; color:#ffffff; border-left:4px solid #1fb889; padding-left:10px; margin:30px 0 14px 0; text-transform:uppercase; letter-spacing:1px; }
  .cards { overflow:hidden; zoom:1; }
  .card { float:left; width:276px; margin:0 14px 14px 0; padding:14px; background:#13213a; border:1px solid #22355a; }
  .card.last { margin-right:0; }
  .card h3 { margin:0 0 6px 0; font-size:14px; color:#5ee0b0; }
  .card p { margin:0; color:#a9b8cf; line-height:19px; }
  .tag { display:inline; background:#1fb889; color:#0b1220; font-size:11px; font-weight:bold; padding:1px 6px; }
  .tag.red { background:#e05a5a; color:#fff; }
  .tag.blue { background:#4d8ff0; color:#fff; }
  table.net { width:100%; border-collapse:collapse; background:#13213a; }
  table.net th { background:#1a2c4d; color:#ffffff; text-align:left; padding:9px; font-size:12px; border:1px solid #22355a; }
  table.net td { padding:9px; border:1px solid #22355a; color:#c3cfe2; font-family:"Courier New", monospace; font-size:12px; }
  .diagram { background:#060b14; border:1px solid #22355a; padding:16px; font-family:"Courier New", monospace; font-size:12px; color:#5ee0b0; line-height:16px; white-space:pre; }
  .terminal { background:#060b14; border:1px solid #22355a; padding:12px; font-family:"Courier New", monospace; font-size:12px; color:#c3cfe2; }
  .terminal .p { color:#1fb889; }
  #rodape { margin-top:36px; background:#0f1a2e; border-top:1px solid #22355a; padding:16px 0; color:#6d7f9c; font-size:11px; }
  .clear { clear:both; }
</style>
</head>
<body>

<div id="topo">
  <div class="wrap">
    <div id="status">
      SERVIDOR: <span class="on">web.lab.local</span><br />
      HTTPS: <span class="on">ATIVO (TLS)</span><br />
      <span id="relogio">--:--:--</span>
    </div>
    <div class="logo">LAB<span>-NET</span>_</div>
    <div class="sub">SENAI FATESG &middot; Engenharia de Software &middot; Cen&aacute;rio 02</div>
    <div class="clear"></div>
  </div>
</div>

<div class="wrap">

  <div id="hero">
    <h1>Per&iacute;metro protegido por <b>pfSense</b>.</h1>
    <p class="lead">Se voc&ecirc; est&aacute; lendo esta p&aacute;gina, sua requisi&ccedil;&atilde;o passou pela rede LAN, foi resolvida pelo
    DNS do firewall e chegou ao servidor Apache sobre HTTPS com certificado autoassinado. Tudo orquestrado
    no VirtualBox.</p>
  </div>

  <h2>Servi&ccedil;os da rede</h2>
  <div class="cards">
    <div class="card">
      <h3>DHCP <span class="tag">pfSense</span></h3>
      <p>Endere&ccedil;amento autom&aacute;tico na faixa 192.168.10.100&ndash;200, com reserva fixa para este servidor.</p>
    </div>
    <div class="card">
      <h3>DNS <span class="tag">pfSense</span></h3>
      <p>DNS Resolver (Unbound) com os nomes <b>web.lab.local</b> e <b>kira.lab.local</b>, entregue via DHCP.</p>
    </div>
    <div class="card last">
      <h3>NTP <span class="tag">pfSense</span></h3>
      <p>Hora sincronizada com a.ntp.br e redistribu&iacute;da para todas as VMs da LAN.</p>
    </div>
    <div class="card">
      <h3>Firewall <span class="tag red">deny by default</span></h3>
      <p>Somente o tr&aacute;fego explicitamente liberado passa. A rede de ger&ecirc;ncia &eacute; invis&iacute;vel para as VMs.</p>
    </div>
    <div class="card">
      <h3>Apache 2 <span class="tag blue">Ubuntu LTS</span></h3>
      <p>Virtual host em 443 com SSL autoassinado e redirecionamento autom&aacute;tico de HTTP para HTTPS.</p>
    </div>
    <div class="card last">
      <h3>Aplica&ccedil;&atilde;o Kira <span class="tag blue">React</span></h3>
      <p>Build web do Kira publicado neste servidor em <a href="https://kira.lab.local/">kira.lab.local</a>. Abra pelo Supermium.</p>
    </div>
  </div>

  <h2>Topologia</h2>
  <div class="diagram">     INTERNET
         |
   [ NAT VirtualBox ]
         | em0 - WAN (DHCP)
  +-------------------+        em2 - MGMT 172.16.99.1/24
  |   pfSense CE 2.7.2 |-------------------- [ Host / Admin ]
  +-------------------+
         | em1 - LAN 192.168.10.1/24
  -------+----------------+-----------------+
         |                |                 |
     [ XP-01 ]        [ XP-02 ]     [ Ubuntu + Apache ]
      DHCP             DHCP          192.168.10.10</div>

  <h2>Plano de endere&ccedil;amento</h2>
  <table class="net">
    <tr><th>Interface</th><th>Rede</th><th>Gateway / IP</th><th>Acesso das VMs</th></tr>
    <tr><td>WAN</td><td>NAT VirtualBox</td><td>DHCP</td><td>Somente via NAT</td></tr>
    <tr><td>LAN</td><td>192.168.10.0/24</td><td>192.168.10.1</td><td>Sim</td></tr>
    <tr><td>MGMT</td><td>172.16.99.0/24</td><td>172.16.99.1</td><td>Bloqueado</td></tr>
  </table>

  <h2>Teste r&aacute;pido</h2>
  <div class="terminal">
    <span class="p">C:\&gt;</span> ping web.lab.local<br />
    Resposta de 192.168.10.10: bytes=32 tempo&lt;1ms TTL=64<br />
    <span class="p">C:\&gt;</span> ping 172.16.99.1<br />
    Esgotado o tempo limite do pedido. &nbsp;<span style="color:#e05a5a">&larr; ger&ecirc;ncia bloqueada</span>
  </div>

</div>

<div id="rodape">
  <div class="wrap">LAB-NET &middot; Wanessa Castro &middot; Laborat&oacute;rio acad&ecirc;mico de redes e seguran&ccedil;a &middot; SENAI FATESG</div>
</div>

<script type="text/javascript">
  function z(n){ return (n < 10 ? '0' : '') + n; }
  function tick(){
    var d = new Date();
    document.getElementById('relogio').innerHTML = 'HORA LOCAL: ' + z(d.getHours()) + ':' + z(d.getMinutes()) + ':' + z(d.getSeconds());
  }
  tick(); setInterval(tick, 1000);
</script>
</body>
</html>
HTMLEOF
chown -R www-data:www-data /var/www/lab
ok "Pagina LAB-NET publicada"

# ---------------------------------------------------------------------
info "4/7 Virtual hosts (lab = padrao, pois o IE do XP nao usa SNI)"
cat > /etc/apache2/sites-available/000-lab.conf <<'EOF'
<VirtualHost *:80>
    ServerName web.lab.local
    ServerAlias 192.168.10.10
    DocumentRoot /var/www/lab
    # /downloads fica em HTTP puro para o IE do XP baixar o Supermium
    <Directory /var/www/lab/downloads>
        Options +Indexes
        Require all granted
    </Directory>
    RewriteEngine On
    RewriteCond %{REQUEST_URI} !^/downloads
    RewriteRule ^ https://web.lab.local%{REQUEST_URI} [R=301,L]
</VirtualHost>

<VirtualHost *:443>
    ServerName web.lab.local
    ServerAlias 192.168.10.10
    DocumentRoot /var/www/lab
    SSLEngine on
    SSLCertificateFile    /etc/ssl/certs/lab.crt
    SSLCertificateKeyFile /etc/ssl/private/lab.key
    # Compatibilidade com o IE do Windows XP (somente laboratorio)
    SSLProtocol all -SSLv3
    SSLCipherSuite HIGH:!aNULL:DES-CBC3-SHA:@SECLEVEL=0
</VirtualHost>
EOF

cat > /etc/apache2/sites-available/010-kira.conf <<'EOF'
<VirtualHost *:80>
    ServerName kira.lab.local
    Redirect permanent / https://kira.lab.local/
</VirtualHost>

<VirtualHost *:443>
    ServerName kira.lab.local
    DocumentRoot /var/www/kira
    SSLEngine on
    SSLCertificateFile    /etc/ssl/certs/lab.crt
    SSLCertificateKeyFile /etc/ssl/private/lab.key
    <Directory /var/www/kira>
        Require all granted
        FallbackResource /index.html
    </Directory>
</VirtualHost>
EOF

a2dissite 000-default default-ssl >/dev/null 2>&1 || true
a2ensite 000-lab 010-kira >/dev/null
mkdir -p /var/www/kira
ok "Virtual hosts criados"

# ---------------------------------------------------------------------
info "5/7 Build web do Kira (pode levar 10-20 min)"
# swap temporario: o build do Expo usa bastante memoria
if [ "$(free -m | awk '/Mem:/{print $2}')" -lt 3500 ] && [ ! -f /swapfile ]; then
  fallocate -l 4G /swapfile && chmod 600 /swapfile && mkswap /swapfile >/dev/null && swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
  ok "Swap de 4 GB criado"
fi

build_kira() {
  if ! command -v node >/dev/null || [ "$(node -v | cut -c2- | cut -d. -f1)" -lt 20 ]; then
    curl -fsSL https://deb.nodesource.com/setup_20.x | bash - && apt-get install -y nodejs || return 1
  fi
  rm -rf "$KIRA_DIR"
  git clone --depth 1 "$KIRA_REPO" "$KIRA_DIR" || return 1
  cd "$KIRA_DIR" || return 1
  npm ci || npm install || return 1
  if grep -q '"vite"' package.json; then
    info "Projeto Vite detectado: npm run build"
    npm run build || return 1
  else
    info "Projeto Expo detectado: expo export --platform web"
    if ! grep -q '"react-native-web"' package.json; then
      CI=1 npx --yes expo install react-dom react-native-web @expo/metro-runtime || return 1
    fi
    CI=1 npx --yes expo export --platform web --output-dir dist || return 1
  fi
  [ -f dist/index.html ] || return 1
  rm -rf /var/www/kira/* && cp -r dist/. /var/www/kira/
}

if build_kira; then
  ok "Kira publicado em https://kira.lab.local"
else
  warn "Build do Kira falhou (detalhes em $LOG). Publicando pagina provisoria."
  cat > /var/www/kira/index.html <<'EOF'
<!DOCTYPE html><html lang="pt-BR"><head><meta charset="utf-8"><title>Kira</title></head>
<body style="font-family:Arial;text-align:center;padding:60px;background:linear-gradient(135deg,#FF6FAE,#FF9F5A,#B388FF);color:#fff">
<h1>Kira</h1><p>beleza, tecnologia, confian&ccedil;a</p><p>Build web em prepara&ccedil;&atilde;o.</p></body></html>
EOF
fi
chown -R www-data:www-data /var/www/kira
cd /

# ---------------------------------------------------------------------
info "6/7 Instalador do Supermium para os XPs"
URL_SM=$(curl -fsSL https://api.github.com/repos/win32ss/supermium/releases/latest \
  | grep -o '"browser_download_url": *"[^"]*"' | cut -d'"' -f4 \
  | grep -i '\.exe$' | grep -i '32' | head -1)
if [ -n "${URL_SM:-}" ] && curl -fL "$URL_SM" -o "/var/www/lab/downloads/$(basename "$URL_SM")"; then
  ok "Supermium em http://${IP_SRV}/downloads/$(basename "$URL_SM")"
else
  warn "Nao achei o instalador automaticamente. Baixe a versao 32-bit em github.com/win32ss/supermium/releases"
  warn "e copie para /var/www/lab/downloads/"
fi

# ---------------------------------------------------------------------
info "7/7 Firewall local (ufw) e NTP apontando para o pfSense"
ufw allow 22/tcp >/dev/null; ufw allow 80/tcp >/dev/null; ufw allow 443/tcp >/dev/null
ufw --force enable >/dev/null
mkdir -p /etc/systemd/timesyncd.conf.d
printf '[Time]\nNTP=%s\n' "$IP_FW" > /etc/systemd/timesyncd.conf.d/pfsense.conf
systemctl restart systemd-timesyncd; timedatectl set-ntp true
ok "ufw ativo (22, 80, 443) e NTP = $IP_FW"

apache2ctl configtest && systemctl reload apache2

# ---------------------------------------------------------------------
echo
echo "================ RESUMO (tire print desta tela) ================"
echo "IP do servidor : $(hostname -I)"
echo "Apache         : $(systemctl is-active apache2)"
apache2ctl -S 2>/dev/null | grep -E 'namevhost|default server'
ss -tlnp | grep -E ':80 |:443 '
timedatectl | grep -E 'NTP service|synchronized'
echo
echo "XP (IE)        : https://web.lab.local"
echo "XP (Supermium) : https://kira.lab.local"
echo "Instalador     : http://${IP_SRV}/downloads/"
echo "Log completo   : $LOG"
echo "================================================================="
