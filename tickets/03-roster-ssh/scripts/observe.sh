#!/usr/bin/env bash
# Coleta somente leitura. Nada aqui instala, apaga, inicia serviço ou reinicia.
set -euo pipefail

hostname_f="$(hostname -f 2>/dev/null || hostname)"
os_id=""
os_version=""
if [ -r /etc/os-release ]; then
  # shellcheck disable=SC1091
  . /etc/os-release
  os_id="${ID:-}"
  os_version="${VERSION_ID:-}"
fi
kernel="$(uname -r)"

echo "HOSTNAME=${hostname_f}"
echo "OS_ID=${os_id}"
echo "OS_VERSION=${os_version}"
echo "KERNEL=${kernel}"

echo "PACKAGES_BEGIN"
if command -v dpkg-query >/dev/null 2>&1; then
  dpkg-query -W -f='${Package} ${Version}\n' 2>/dev/null || true
elif command -v rpm >/dev/null 2>&1; then
  rpm -qa --queryformat '%{NAME} %{VERSION}-%{RELEASE}\n' 2>/dev/null || true
fi
echo "PACKAGES_END"

echo "SSHD_BEGIN"
if command -v sshd >/dev/null 2>&1; then
  sshd -T 2>/dev/null | awk 'BEGIN{IGNORECASE=1}
    $1=="protocol"{print "Protocol="$2}
    $1=="loglevel"{print "LogLevel="$2}
    $1=="x11forwarding"{print "X11Forwarding="$2}
    $1=="maxauthtries"{print "MaxAuthTries="$2}
    $1=="ignorerhosts"{print "IgnoreRhosts="$2}
    $1=="hostbasedauthentication"{print "HostbasedAuthentication="$2}
    $1=="permitrootlogin"{print "PermitRootLogin="$2}
    $1=="permitemptypasswords"{print "PermitEmptyPasswords="$2}' || true
fi
echo "SSHD_END"

stat_line() {
  local label="$1"
  local path="$2"
  if [ ! -e "$path" ]; then
    return 0
  fi
  if stat -c '%a %U %G' "$path" >/dev/null 2>&1; then
    echo "${label} $(stat -c '%a %U %G' "$path")"
  elif stat -f '%OLp %Su %Sg' "$path" >/dev/null 2>&1; then
    echo "${label} $(stat -f '%OLp %Su %Sg' "$path")"
  fi
}

echo "FILES_BEGIN"
stat_line sshd_config /etc/ssh/sshd_config
priv="$(ls /etc/ssh/ssh_host_*_key 2>/dev/null | head -n 1 || true)"
pub="$(ls /etc/ssh/ssh_host_*_key.pub 2>/dev/null | head -n 1 || true)"
[ -n "${priv}" ] && stat_line ssh_host_private_keys "$priv"
[ -n "${pub}" ] && stat_line ssh_host_public_keys "$pub"
echo "FILES_END"
