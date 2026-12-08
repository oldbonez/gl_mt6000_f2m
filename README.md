# gl-mt6000-f2m

A repository for managing small and medium fleets of GL.iNet GL-MT6000 (Flint 2) devices.

## Philosophy

Everything should be automated and simplified as much as possible without introducing unnecessary operational risk.

The primary goals are:

- Repeatable upgrades
- Consistent configurations
- Easy disaster recovery
- Minimal downtime
- Documentation of known-good practices

---

## Major Upgrades

Major upgrades are performed **without preserving settings**.

Examples:

- OpenWrt 23.x → 24.x
- GL.iNet firmware branch upgrades
- Any upgrade where configuration compatibility is uncertain

### Process

1. Export package list
2. Export UCI configuration
3. Create a sysupgrade backup
4. Verify firmware image checksum
5. Upgrade using:
   - GL.iNet UI with **Keep Settings** unchecked, or
   - `sysupgrade -n`

> Always perform upgrades over a wired Ethernet connection.

6. Reinstall packages
   - Copy the package list and configuration backup to `/tmp`
   - Run:

   ```sh
   opkg update
   opkg_update.sh packages.txt
   ```

7. Review configuration differences in a separate terminal:

   ```sh
   sdiff old_uci_export.txt new_uci_export.txt
   ```

8. Reboot

Configuration is migrated manually to avoid carrying deprecated settings, obsolete package configurations, and legacy UCI options into a new release.

---

## Minor Upgrades

Minor upgrades are performed **with settings preservation**.

Examples:

- 4.7.0 → 4.7.4
- Security fixes
- Maintenance releases

### Process

1. Export package list
2. Export UCI configuration
3. Create a sysupgrade backup
4. Verify firmware image checksum
5. Upgrade using:
   - GL.iNet UI with **Keep Settings** checked, or
   - `sysupgrade -c`

> Always perform upgrades over a wired Ethernet connection.

6. Reinstall packages if required
   - Copy the package list and configuration backup to `/tmp`
   - Run:

   ```sh
   opkg update
   opkg_update.sh packages.txt
   ```

7. Review configuration differences:

   ```sh
   sdiff old_uci_export.txt new_uci_export.txt
   ```

8. Reboot

---

## Personal Baseline Configuration

The following settings are used on the author's own GL-MT6000 deployments:

1. Hardware offloading disabled
2. SQM enabled using `piece_of_cake.qos`
3. DNS-over-QUIC enabled
4. Maximum router security and diagnostics enabled
5. ACME DNS challenge certificates
6. VPNs deployed where appropriate

### Notes

- `piece_of_cake.qos` is intentionally selected for simplicity and predictable behaviour.
- Manual review using `sdiff` is preferred over blindly restoring old settings.
- Stable releases are preferred over snapshots and experimental firmware.
- Every upgrade should begin with a complete backup and package inventory export.

---

## Repo structure
<pre>
  ├── conf
  │   └── sysupgrade.conf
  ├── docs
  │   └── dns_he_dyndns_api_key.md
  ├── LICENSE
  ├── README.md
  └── scripts
      ├── 99-rps
      ├── dns_he_ddns.sh
      ├── f2m_backup.sh
      ├── flint_tune.sh
      └── opkg-update.sh
</pre>

### Included configuration
`sysupgrade.conf` sample sysupgrade to keep the acme ddns and rps settings

### Included scripts

| Script | Purpose |
|----------|----------|
| `f2m_backup.sh` | Export packages, UCI configuration, system information, and sysupgrade backup |
| `opkg-update.sh` | Reinstall packages from an exported package list |
| `flint_tune.sh` | Apply baseline performance and tuning settings |
| `dns_he_ddns.sh` | Hurricane Electric Dynamic DNS integration (hacked until GL_Inet decides to bring more recent ACME versions) |
| `99-rps` | Packet steering and networking performance tuning |

### Included docs

| Name | Purpose |
|------|---------|
|`dns_he_dyndns_api_key.md` | An extensive document about backporting ACME HE DDNS API key functionality into the existing package provided by GL.iNet |
