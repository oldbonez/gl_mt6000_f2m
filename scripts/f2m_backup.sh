#!/bin/sh
# Script to dump GL-MT6000 information.
# Can also be used on other OpenWrt derivatives.
#
# Result:
#   /tmp/<hostname>_<date>_backup_bundle.tar.gz
#
# Retrieval:
#   scp -O root@router:/tmp/*_backup_bundle.tar.gz /my/dest/dir
#
set -euo pipefail

HOSTNAME="$(uci get system.@system[0].hostname)"
DATE="$(date +%Y%m%d)"
BACKUP_DIR="/tmp/${HOSTNAME}_${DATE}"

pkg_collect() {
    opkg list-installed | awk -F ' - ' '{print $1}' > \
        "${BACKUP_DIR}/${HOSTNAME}_${DATE}_packages.txt"
  }

uci_export() {
    uci export > "${BACKUP_DIR}/${HOSTNAME}_${DATE}_uci_export.txt"
  }

sysbkp() {
    sysupgrade -b "${BACKUP_DIR}/${HOSTNAME}_${DATE}_config.tar.gz"
  }

system_info() {
    ubus call system board \
        > "${BACKUP_DIR}/${HOSTNAME}_${DATE}_system.json"
    }

manifest(){
    cat > "${BACKUP_DIR}/${HOSTNAME}_${DATE}_manifest.txt" <<EOF
    Hostname: ${HOSTNAME}
    Date: ${DATE}
    Generated: $(date)
EOF
   }

bundle() {
    tar czf "/tmp/${HOSTNAME}_${DATE}_backup_bundle.tar.gz" \
        -C /tmp "${HOSTNAME}_${DATE}"
    }


    checksum() {
        sha256sum "/tmp/${HOSTNAME}_${DATE}_backup_bundle.tar.gz" \
            > "/tmp/${HOSTNAME}_${DATE}_backup_bundle.tar.gz.sha256"
    }

main() {
    mkdir -p "${BACKUP_DIR}" || exit 1

    pkg_collect
    uci_export
    system_info
    sysbkp
    manifest
    bundle
    checksum
}

main
