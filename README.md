# ViuCore – Installation

ViuCore ist ein Wand-Display für Home Assistant: Tablets im Haus zeigen Energie, Wetter, Geräte und Kameras und schalten Licht, Rollos und mehr.

> **Beta:** ViuCore ist eine Beta-Version. Funktionen können sich noch ändern, Fehler sind möglich – bitte regelmäßig sichern.

## Voraussetzungen

- Raspberry Pi 4/5 mit 64-bit-System oder ein Linux-Rechner (Debian, Ubuntu, Raspberry Pi OS; arm64 oder amd64)
- Home Assistant im selben Netz
- Docker – wird vom Skript auf Wunsch installiert

## Installieren

```bash
curl -fsSLO https://raw.githubusercontent.com/eventsbrich/viucore-install/main/install.sh
bash install.sh
```

Am Ende zeigt das Skript die Adresse (z. B. `http://192.168.1.20:8080`) und den **Einrichtungscode**. Im Browser öffnen, Code eingeben, Konto anlegen – der Assistent führt durch Home Assistant, Räume und Tablets.

Optionen: `bash install.sh --port 8090`, `--dir /opt/viucore`, `--yes` (ohne Rückfragen).

## Aktualisieren

In ViuCore unter **Verwaltung → Updates** per Klick, oder:

```bash
bash install.sh --update
```

## Lizenz

ViuCore ist keine Open-Source-Software. Die Nutzungsbedingungen stehen nach der Installation unter `http://<rechner>:8080/lizenz`. Lizenzschlüssel sind derzeit nicht nötig.

Gefällt dir ViuCore? Über eine Spende freue ich mich: [paypal.me/DennisBrich](https://www.paypal.me/DennisBrich)
