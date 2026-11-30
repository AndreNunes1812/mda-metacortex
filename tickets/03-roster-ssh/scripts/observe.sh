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
