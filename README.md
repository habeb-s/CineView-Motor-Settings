# CineView Motor Settings

### Your Satellite Collection. Perfectly Organized.

CineView Motor Settings is a professionally organized satellite channel collection designed for Enigma2 receivers, delivering a refined, intuitive, and efficient television browsing experience.

Built for fixed-dish, motorized and multi-satellite systems, CineView brings together thousands of satellite services into carefully structured bouquets, eliminating unnecessary clutter and making your favorite channels easier to find.

## CineView Settings Manager — 1.0.0

Install, update and restore all four CineView editions directly from your Enigma2 receiver using the new Settings Manager plugin.

```sh
wget -O /tmp/cineview-manager.sh https://raw.githubusercontent.com/habeb-s/CineView-Motor-Settings/main/plugin/installer.sh && sh /tmp/cineview-manager.sh
```

Restart the Enigma2 GUI, then open **CineView Settings Manager** from the Plugins menu. Installing the plugin alone does not change your channel lists.

- **Green:** Install the selected edition.
- **Yellow:** Check for updates.
- **Blue:** Open Backup Manager.
- **MENU in Backup Manager:** Lock or unlock any selected backup. Multiple protected backups are excluded from the five-ordinary-backup retention limit and cannot be deleted until unlocked.
- Signed release manifests and package integrity verification protect the download process.

## Key Features

- **Extensive Satellite Coverage** — Organized satellite collections covering orbital positions from East to West.
- **Intelligent Bouquet Organization** — Carefully categorized sports, movies, entertainment, documentaries, news, and children's channels.
- **Dedicated Premium Bouquets** — Including beIN, OSN, MyHD, Sky Italia, Arena Sport, SuperSport, Pink, and more.
- **Optimized Channel Navigation** — Logical channel sequences, grouped channel families, and removal of redundant service references.
- **Refined Satellite Database** — Verified service references and corrected transponder parameters.
- **Pure DVB Experience** — No IP-based channel references or dependencies on external streaming services.
- **Smart Installation** — A colorful, automated installer with package integrity verification.
- **Backup & Recovery** — Automatic backup of existing channel settings with a direct restoration command.
- **Configuration Protection** — Preserves existing tuner, DiSEqC, and motor configurations.
- **Broad Enigma2 Compatibility** — Designed for different Enigma2 receivers and architectures.

## Latest Release

**Version 2026.12.17.5**

- Four editions built from one unified satellite database.
- Redesigned satellite favorites with the ◈ prefix and shorter main bouquets.
- Refined sports, movies, entertainment, news, documentaries and regional sections.
- Updated MyHD, Thmanyah, ATV Al-Adalah and CANAL+ SPORT 6 service organization.
- Public editions use the same verified channel layout for each included satellite.

## Choose Your Edition

| Edition | Satellite coverage | TV bouquets | Database services |
|---|---|---:|---:|
| **CineView Duo** | Badr 26°E • Nilesat 7°W/8°W | 15 | 1,623 |
| **CineView Trio** | Duo + Hot Bird 13°E | 22 | 3,177 |
| **CineView Quad** | Trio + Eutelsat 16°E | 29 | 4,458 |
| **CineView Motor** | Full motorized satellite collection | 74 | 16,705 |

Duo, Trio and Quad include all seven organized satellite bouquets for each selected satellite, plus the project information bouquet. They use a filtered channel database while retaining the complete satellite/transponder definition file.

## Direct Channel Installation (Optional)

Choose the corresponding command and run it through your receiver terminal. The installer replaces existing channel lists after creating a backup.

### CineView Duo

```sh
wget -O /tmp/cineview-installer.sh https://raw.githubusercontent.com/habeb-s/CineView-Motor-Settings/main/editions/duo/installer.sh && sh /tmp/cineview-installer.sh
```

### CineView Trio

```sh
wget -O /tmp/cineview-installer.sh https://raw.githubusercontent.com/habeb-s/CineView-Motor-Settings/main/editions/trio/installer.sh && sh /tmp/cineview-installer.sh
```

### CineView Quad

```sh
wget -O /tmp/cineview-installer.sh https://raw.githubusercontent.com/habeb-s/CineView-Motor-Settings/main/editions/quad/installer.sh && sh /tmp/cineview-installer.sh
```

### CineView Motor

```sh
wget -O /tmp/cineview-installer.sh https://raw.githubusercontent.com/habeb-s/CineView-Motor-Settings/main/installer.sh && sh /tmp/cineview-installer.sh
```

## Backup & Restore

The installer automatically backs up your existing channel settings, verifies the downloaded package, and requests an Enigma2 GUI restart without rebooting the receiver. Save the direct restore command printed by the installer. It includes your exact backup path and can be used to restore your previous channel list without a menu. Local OpenWebif is required.

## Our Philosophy

Less clutter. Better organization. Effortless navigation.

CineView Motor Settings is more than a channel list — it is a thoughtfully organized satellite experience built for enthusiasts who value precision, simplicity, and quality.

## Acknowledgments

Special thanks to [@ciefp](https://github.com/ciefp) for his valuable contribution to the Enigma2 satellite community and for the original satellite settings that served as the foundation for the CineView channel collections.

**CineView bouquet organization, interface design and plugin development by habeb-s © 2026.**

*CineView — Elevate Your Satellite Experience.*
