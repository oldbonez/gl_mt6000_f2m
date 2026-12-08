#!/usr/bin/env sh

########################################################################
# Hurricane Electric DDNS TXT hook for acme.sh
#
# Uses HE Dynamic DNS TXT record support instead of dns.he.net login.
#
# Required credentials:
#
#   HE_DDNS_HOSTNAME="_acme-challenge.hostname.domain.name"
#   HE_DDNS_PASSWORD="YOUR_DDNS_KEY"
#
########################################################################

dns_he_ddns_add() {
  _full_domain="$1"
  _txt_value="$2"

  _info "Using Hurricane Electric DDNS TXT API"

  HE_DDNS_HOSTNAME="${HE_DDNS_HOSTNAME:-$(_readaccountconf_mutable HE_DDNS_HOSTNAME)}"
  HE_DDNS_PASSWORD="${HE_DDNS_PASSWORD:-$(_readaccountconf_mutable HE_DDNS_PASSWORD)}"

  if [ -z "$HE_DDNS_HOSTNAME" ] || [ -z "$HE_DDNS_PASSWORD" ]; then
    _err "HE_DDNS_HOSTNAME or HE_DDNS_PASSWORD not defined"
    return 1
  fi

  _saveaccountconf_mutable HE_DDNS_HOSTNAME "$HE_DDNS_HOSTNAME"
  _saveaccountconf_mutable HE_DDNS_PASSWORD "$HE_DDNS_PASSWORD"

  _debug "Hostname: $HE_DDNS_HOSTNAME"
  _debug "Updating TXT challenge"

  response="$(_post \
    "hostname=${HE_DDNS_HOSTNAME}&password=${HE_DDNS_PASSWORD}&txt=${_txt_value}" \
    "https://dyn.dns.he.net/nic/update")"

  _debug2 response "$response"

  case "$response" in
    good*)
      _info "TXT record updated successfully."
      return 0
      ;;
    nochg*)
      _info "TXT record already contains requested value."
      return 0
      ;;
    badauth*)
      _err "HE DDNS authentication failed."
      return 1
      ;;
    notfqdn*)
      _err "HE DDNS rejected hostname as not fully qualified."
      return 1
      ;;
    *)
      _err "Unexpected HE DDNS response: $response"
      return 1
      ;;
  esac
}

dns_he_ddns_rm() {
  _full_domain="$1"
  _txt_value="$2"

  _info "Cleaning HE DDNS TXT challenge"

  HE_DDNS_HOSTNAME="${HE_DDNS_HOSTNAME:-$(_readaccountconf_mutable HE_DDNS_HOSTNAME)}"
  HE_DDNS_PASSWORD="${HE_DDNS_PASSWORD:-$(_readaccountconf_mutable HE_DDNS_PASSWORD)}"

  if [ -z "$HE_DDNS_HOSTNAME" ] || [ -z "$HE_DDNS_PASSWORD" ]; then
    _err "HE_DDNS_HOSTNAME or HE_DDNS_PASSWORD not defined"
    return 1
  fi

  response="$(_post \
    "hostname=${HE_DDNS_HOSTNAME}&password=${HE_DDNS_PASSWORD}&txt=" \
    "https://dyn.dns.he.net/nic/update")"

  _debug2 response "$response"

  case "$response" in
    good*)
      _info "TXT challenge cleaned."
      return 0
      ;;
    nochg*)
      _info "TXT challenge already clean."
      return 0
      ;;
    badauth*)
      _err "HE DDNS authentication failed during cleanup."
      return 1
      ;;
    *)
      _err "Unexpected HE DDNS cleanup response: $response"
      return 1
      ;;
  esac
}