# Hurricane Electric DDNS TXT Records with ACME on GL.iNet Flint 2 (MT6000)

## Overview

This guide describes how to obtain and automatically renew Let's Encrypt certificates on a GL.iNet Flint 2 using:

- Hurricane Electric Authoritative DNS
- Hurricane Electric Dynamic DNS TXT records
- ACME DNS-01 validation
- LuCI ACME integration
- ECC certificates

The procedure has been validated on:

- GL.iNet Flint 2 (MT6000)
- GL.iNet firmware 4.11.x
- Hurricane Electric DNS
- Let's Encrypt Staging
- Let's Encrypt Production
- OpenWrt ACME
- LuCI ACME

---

# Why Use Hurricane Electric DDNS TXT Records?

The legacy Hurricane Electric provider:

```text
dns_he
```

requires:

```text
HE_Username
HE_Password
```

which typically means storing Hurricane Electric account credentials on the router.

The DDNS TXT approach uses a dedicated key tied to a single TXT record:

```text
_acme-challenge.example.com
```

Benefits:

- Compatible with Hurricane Electric accounts protected by 2FA
- No portal password stored on the router
- Principle of least privilege
- Automatic renewals
- Better suited for embedded and network appliances

---

# Package Versions

Check installed ACME packages:

```bash
opkg list-installed | grep acme
```

Example:

```text
acme - 3.0.1-1
acme-dnsapi - 3.0.1-1
luci-app-acme
```

Some GL.iNet firmware releases ship older ACME builds and may not include the upstream Hurricane Electric DDNS provider.

---

# Provider Selection

There are two supported approaches.

## Option 1 - Official Upstream Provider (Recommended)

Newer acme.sh releases include:

```text
dns_he_ddns.sh
```

Verify:

```bash
ls /usr/lib/acme/dnsapi | grep dns_he_ddns
```

If present, use the upstream provider.

Configuration requires only:

```text
HE_DDNS_KEY
```

Example:

```bash
uci add_list acme.test.credentials='HE_DDNS_KEY="YOUR_DDNS_KEY"'
```

The challenge hostname is automatically handled by acme.sh.

No hostname configuration is required.

---

## Option 2 - Repository Workaround Provider

Repository:

```text
gl_mt6000_f2m
```

Location:

```text
scripts/dns_he_ddns.sh
```

Use this provider if your firmware does not ship the upstream version.

Install:

```bash
cp dns_he_ddns.sh /usr/lib/acme/dnsapi/
chmod 755 /usr/lib/acme/dnsapi/dns_he_ddns.sh
```

Unlike the upstream implementation, this version requires:

```text
HE_DDNS_HOSTNAME
HE_DDNS_PASSWORD
```

Example:

```bash
uci add_list acme.test.credentials='HE_DDNS_HOSTNAME="_acme-challenge.test.oldbone.systems"'
uci add_list acme.test.credentials='HE_DDNS_PASSWORD="YOUR_DDNS_KEY"'
```

The hostname must match the TXT record configured in Hurricane Electric DNS.

---

## Preserve the Workaround Provider Across Firmware Upgrades

Add it to the sysupgrade keep list:

```bash
echo "/usr/lib/acme/dnsapi/dns_he_ddns.sh" >> /etc/sysupgrade.conf
```

Verify:

```bash
grep dns_he_ddns /etc/sysupgrade.conf
```

Backup a second copy:

```bash
cp /usr/lib/acme/dnsapi/dns_he_ddns.sh \
   /root/dns_he_ddns.sh
```

or store it in Git.

---

# Create Service Hostname

Example:

```text
test.oldbone.systems
```

Create DNS records:

```text
A      test.oldbone.systems      PUBLIC_IPV4
AAAA   test.oldbone.systems      PUBLIC_IPV6
```

Verify:

```bash
dig test.oldbone.systems
```

---

# Create ACME Challenge Record

Create:

```text
_acme-challenge.test.oldbone.systems
```

Type:

```text
TXT
```

Initial value:

```text
Acme challenge key
```

---

# Enable Hurricane Electric Dynamic DNS

Login to:

```text
https://dns.he.net
```

Open:

```text
_acme-challenge.test.oldbone.systems
```

Enable:

```text
Enable entry for dynamic dns
```

Generate the DDNS key.

Record:

```text
Hostname:
_acme-challenge.test.oldbone.systems

DDNS Key:
<generated-key>
```

---

# Validate DDNS Manually

Before configuring ACME, verify DDNS updates.

Example:

```bash
curl "https://dyn.dns.he.net/nic/update" \
  -d "hostname=_acme-challenge.test.oldbone.systems" \
  -d "password=YOUR_DDNS_KEY" \
  -d "txt=test123"
```

Verify:

```bash
drill TXT _acme-challenge.test.oldbone.systems
```

Expected:

```text
"test123"
```

Do not continue until this succeeds.

---

# Configure ACME in LuCI

Navigate to:

```text
Services
→ ACME Certificates
```

Create a certificate.

Settings:

```text
Enabled                Yes
Use staging server     Yes
Key size               ECC 384
Validation method      DNS
DNS provider           dns_he_ddns
Use for uhttpd         Enabled
```

Domains:

```text
test.oldbone.systems
```

---

# UCI Examples

## Official Provider

```bash
uci set acme.test=cert

uci set acme.test.enabled='1'
uci set acme.test.use_staging='1'

uci set acme.test.keylength='ec-384'
uci set acme.test.validation_method='dns'
uci set acme.test.dns='dns_he_ddns'

uci add_list acme.test.domains='test.oldbone.systems'

uci add_list acme.test.credentials='HE_DDNS_KEY="YOUR_DDNS_KEY"'

uci set acme.test.update_uhttpd='1'

uci commit acme
```

---

## Repository Workaround Provider

```bash
uci set acme.test=cert

uci set acme.test.enabled='1'
uci set acme.test.use_staging='1'

uci set acme.test.keylength='ec-384'
uci set acme.test.validation_method='dns'
uci set acme.test.dns='dns_he_ddns'

uci add_list acme.test.domains='test.oldbone.systems'

uci add_list acme.test.credentials='HE_DDNS_HOSTNAME="_acme-challenge.test.oldbone.systems"'
uci add_list acme.test.credentials='HE_DDNS_PASSWORD="YOUR_DDNS_KEY"'

uci set acme.test.update_uhttpd='1'

uci commit acme
```

---

# Monitor Issuance

Watch logs:

```bash
logread -f
```

Expected:

```text
Using Hurricane Electric DDNS API
TXT record updated successfully
```

---

# Move to Production

After staging succeeds:

Uncheck:

```text
Use staging server
```

Save & Apply.

Force issuance:

```bash
/usr/lib/acme/acme.sh \
  --home /etc/acme \
  --issue \
  --force \
  -d test.oldbone.systems \
  --dns dns_he_ddns \
  --ecc
```

Expected:

```text
Your cert is in:
/etc/acme/test.oldbone.systems/test.oldbone.systems.cer

Your cert key is in:
/etc/acme/test.oldbone.systems/test.oldbone.systems.key

And the full chain certs is there:
/etc/acme/test.oldbone.systems/fullchain.cer
```

---

# Verify Certificate

Issuer:

```bash
openssl x509 \
  -in /etc/acme/test.oldbone.systems/fullchain.cer \
  -noout -issuer
```

Expected:

```text
issuer=C = US, O = Let's Encrypt, CN = YR1
```

Subject:

```bash
openssl x509 \
  -in /etc/acme/test.oldbone.systems/fullchain.cer \
  -noout -subject
```

Expected:

```text
subject=CN = test.oldbone.systems
```

---

# Configure Web Servers

Issuing a certificate does not guarantee it is being served.

GL.iNet systems may have:

- uhttpd
- nginx
- GL.iNet management frontend
- reverse proxies

---

## Identify HTTPS Listener

Check:

```bash
ss -lntp | grep -E ':(443|8443)'
```

Example:

```text
LISTEN *:443  nginx
LISTEN *:8443 uhttpd
```

---

## Verify Active Certificate

From another system:

```bash
openssl s_client \
  -connect test.oldbone.systems:443 \
  -servername test.oldbone.systems </dev/null 2>/dev/null \
  | openssl x509 -noout -issuer -subject
```

Expected:

```text
issuer=C = US, O = Let's Encrypt, CN = YR1
subject=CN = test.oldbone.systems
```

---

# Configure uhttpd

Inspect:

```bash
uci show uhttpd | grep -E 'cert|key'
```

Update if necessary:

```bash
uci set uhttpd.main.key='/etc/acme/test.oldbone.systems/test.oldbone.systems.key'
uci set uhttpd.main.cert='/etc/acme/test.oldbone.systems/fullchain.cer'

uci commit uhttpd

/etc/init.d/uhttpd restart
```

---

# Configure nginx (GL.iNet)

Check:

```bash
grep -R "ssl_certificate" /etc/nginx
```

Factory configuration often uses:

```nginx
ssl_certificate /etc/nginx/nginx.cer;
ssl_certificate_key /etc/nginx/nginx.key;
```

Edit:

```bash
vi /etc/nginx/conf.d/gl.conf
```

Replace with:

```nginx
ssl_certificate /etc/acme/test.oldbone.systems/fullchain.cer;
ssl_certificate_key /etc/acme/test.oldbone.systems/test.oldbone.systems.key;
```

Validate:

```bash
nginx -t
```

Reload:

```bash
/etc/init.d/nginx reload
```

---

# Wildcard Certificates

## Create Challenge Record

Create:

```text
_acme-challenge.oldbone.systems
```

Enable Dynamic DNS and generate a DDNS key.

---

## Wildcard Domains

Request:

```text
oldbone.systems
*.oldbone.systems
```

---

### Official Provider

```bash
uci add_list acme.wildcard.credentials='HE_DDNS_KEY="YOUR_DDNS_KEY"'
```

---

### Repository Workaround Provider

```bash
uci add_list acme.wildcard.credentials='HE_DDNS_HOSTNAME="_acme-challenge.oldbone.systems"'
uci add_list acme.wildcard.credentials='HE_DDNS_PASSWORD="YOUR_DDNS_KEY"'
```

---

## Covered Hosts

Wildcard certificates cover:

```text
test.oldbone.systems
grafana.oldbone.systems
jenkins.oldbone.systems
vault.oldbone.systems
vpn.oldbone.systems
```

They do not cover:

```text
foo.bar.oldbone.systems
```

because wildcards only match a single DNS label.

---
# Switching from the unofficial provider to the official one

## Dump current config and delete old credentials

1. Log into your router
1. execute
```text
uci show acme > /tmp/acme_$(date +%Y%m%d%h%m)
uci delete acme.host.credentials # replace host with the actual entry
```

## Add the DDNS key as the only credential

```text
uci add_list acme.host.credentials='HE_DDNS_KEY="xxxxxx"'
uci commit acme
uci show acme.host
```
1. verify leftovers from the old unofficial provider and delete them
```text
grep -n 'HE_DDNS' /etc/acme/account.conf          # look first
sed -i '/^SAVED_HE_DDNS_\(HOSTNAME\|PASSWORD\)=/d' /etc/acme/account.conf
```

This way uci nvram settings are the only authorative source of truth

## Testing the official provider

Sample commands to test the switch. Adjust with your real values

```text
export HE_DDNS_KEY='xxxxx'
/usr/lib/acme/acme.sh --home /tmp/acme-test --issue --server letsencrypt_test \
  --accountemail yourmail@yourdomain.com --dns dns_he_ddns --keylength ec-384 \
  -d xxxx.xxxx.systems --force --debug
echo $?

rm -rf /tmp/acme-test
```


# Tested Environment

- Hurricane Electric Authoritative DNS
- Hurricane Electric DDNS TXT API
- GL.iNet Flint 2 (MT6000)
- OpenWrt ACME
- LuCI ACME
- ECC Certificates
- Let's Encrypt Staging
- Let's Encrypt Production
- DNS-01 Validation
- Automatic TXT Updates Using DDNS Keys
- nginx Integration
- uhttpd Integration
- Certificate Verification Using OpenSSL
