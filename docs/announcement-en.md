# Introducing CineView Settings Manager 1.0.0

**Your satellites. Your favorites. Your choice.**

Meet CineView Settings Manager, a dedicated Enigma2 plugin that brings the CineView satellite collections directly to your receiver. Enjoy organized channel bouquets and switch between four editions without using a computer to transfer channel files.

![CineView Settings Manager](media/cineview-1.0.0-en.png)

## Four editions, one manager

- **Duo:** Badr 26°E and Nilesat 7°W.
- **Trio:** Duo + Hot Bird 13°E.
- **Quad:** Trio + Eutelsat 16°E.
- **Motor:** The complete public multi-satellite collection.

Explore dedicated sports, movies, news, entertainment and premium bouquet groups, with a consistent layout across the included satellites.

## Your original favorites stay in your hands

- Install and update directly from the plugin.
- Automatic backup before replacing your channel lists.
- Protect as many individual backups as you need. In Backup Manager, highlight a backup and press **MENU** to lock or unlock it.
- Protected backups are kept separately from the latest five ordinary backups and cannot be deleted until unlocked.
- Restore your preferred backup whenever you want.
- Tuner, DiSEqC and motor settings are preserved. A GUI restart applies the channel list without rebooting the receiver.
- Signed release manifests and SHA-256 checks protect the integrity of downloads.

## Installation

Run this command as root in your receiver terminal, then restart the Enigma2 GUI and open **CineView Settings Manager** from the Plugins menu. Installing the plugin alone does not replace your favorites.

```sh
wget -O /tmp/cineview-manager.sh https://raw.githubusercontent.com/habeb-s/CineView-Motor-Settings/main/plugin/installer.sh && sh /tmp/cineview-manager.sh
```

Tested on Vu+ Duo 4K SE (OpenATV, OpenBH 6 and OpenPLi), Dreambox DM920 and Octagon SF8008. Compatibility may vary by image; reception and subscription access depend on your setup.

Project: https://github.com/habeb-s/CineView-Motor-Settings

**Design & Development by habeb-s © 2026**
