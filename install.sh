#!/usr/bin/env bash
# ViuCore – Installation auf Raspberry Pi oder Linux (Debian/Ubuntu/Raspberry Pi OS, arm64 oder amd64)
#
#   bash install.sh               interaktiv
#   bash install.sh --yes         ohne Rückfragen (Docker wird bei Bedarf installiert)
#   bash install.sh --dir /opt/viucore --port 8090
#   bash install.sh --update      vorhandene Installation auf die neueste Version bringen
#
# Erzeugt von apps/web/scripts/make-install.mjs (ViuCore 0.95.6) – nicht von Hand ändern.
set -euo pipefail

DIR="${HOME}/viucore"; PORT=8080; YES=0; UPDATE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dir) DIR="$2"; shift 2 ;;
    --port) PORT="$2"; shift 2 ;;
    --yes|-y) YES=1; shift ;;
    --update) UPDATE=1; shift ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) echo "Unbekannte Option: $1"; exit 1 ;;
  esac
done

B=$(tput bold 2>/dev/null || true); N=$(tput sgr0 2>/dev/null || true)
say() { echo "${B}▸ $*${N}"; }
ask() { [ "$YES" = 1 ] && return 0; read -r -p "$1 [J/n] " a; [ -z "$a" ] || [ "$a" = j ] || [ "$a" = J ] || [ "$a" = y ]; }
die() { echo "✗ $*" >&2; exit 1; }
SUDO=""; [ "$(id -u)" -ne 0 ] && SUDO="sudo"

# ViuCore-Schriftzug im Verlauf Minze → Violett (ohne Farben, wenn das Terminal keine kann)
farbe() { [ "$(tput colors 2>/dev/null || echo 0)" -ge 256 ] && tput setaf "$1" 2>/dev/null || true; }
banner() {
  echo
  farbe 122; echo "   ██╗   ██╗██╗██╗   ██╗ ██████╗ ██████╗ ██████╗ ███████╗"
  farbe 121; echo "   ██║   ██║██║██║   ██║██╔════╝██╔═══██╗██╔══██╗██╔════╝"
  farbe 115; echo "   ██║   ██║██║██║   ██║██║     ██║   ██║██████╔╝█████╗  "
  farbe 111; echo "   ╚██╗ ██╔╝██║██║   ██║██║     ██║   ██║██╔══██╗██╔══╝  "
  farbe 105; echo "    ╚████╔╝ ██║╚██████╔╝╚██████╗╚██████╔╝██║  ██║███████╗"
  farbe 141; echo "     ╚═══╝  ╚═╝ ╚═════╝  ╚═════╝ ╚═════╝ ╚═╝  ╚═╝╚══════╝"
  echo "${N}"
  echo "   ${B}Wand-Display für Home Assistant${N}  ·  Beta  ·  Installation"
  echo
}
banner

# ---------- Voraussetzungen ----------
[ "$(uname -s)" = Linux ] || die "Dieses Skript ist für Linux (z. B. Raspberry Pi OS)."
case "$(uname -m)" in aarch64|arm64|x86_64|amd64) ;; *) die "Nicht unterstützte Plattform $(uname -m) – nötig ist arm64 (Raspberry Pi 4/5 mit 64-bit-System) oder amd64." ;; esac
command -v curl >/dev/null || { say "Installiere curl …"; $SUDO apt-get update -qq && $SUDO apt-get install -y -qq curl; }

if ! command -v docker >/dev/null; then
  ask "Docker ist nicht installiert. Jetzt installieren (offizielles Skript von get.docker.com)?" || die "Ohne Docker geht es nicht."
  say "Installiere Docker …"
  curl -fsSL https://get.docker.com | $SUDO sh
  [ -n "$SUDO" ] && $SUDO usermod -aG docker "$USER" || true
fi
DOCKER="docker"; docker info >/dev/null 2>&1 || DOCKER="$SUDO docker"
$DOCKER compose version >/dev/null 2>&1 || die "Docker Compose fehlt – bitte Docker aktualisieren (Paket docker-compose-plugin)."

# ---------- Ordner und Port ----------
if [ "$UPDATE" = 1 ]; then
  [ -f "$DIR/compose.yaml" ] || die "Keine Installation in $DIR gefunden (Option --dir?)."
else
  if [ -f "$DIR/compose.yaml" ]; then
    ask "In $DIR ist ViuCore schon installiert. Nur auf die neueste Version bringen?" && UPDATE=1 || die "Abgebrochen."
  fi
fi
if [ "$UPDATE" = 0 ]; then
  if command -v ss >/dev/null && ss -ltn "( sport = :$PORT )" | grep -q LISTEN; then
    die "Port $PORT ist schon belegt – mit --port einen anderen wählen, z. B. --port 8090."
  fi
  say "Lege $DIR an …"
  mkdir -p "$DIR/data"
  echo 'IyBWaXVDb3JlIHN0YXJ0ZW46ICBkb2NrZXIgY29tcG9zZSB1cCAtZCAgIOKGkiAgaHR0cDovLzxyZWNobmVyPjo4MDgwCiMgVXBkYXRlczogVmVyd2FsdHVuZyDihpIgVXBkYXRlcyAoZGVyIEhlbGZlciB1bnRlbiBzcGllbHQgc2llIHBlciBLbGljayBlaW4pIG9kZXIgdm9uIEhhbmQ6CiMgICBkb2NrZXIgY29tcG9zZSBwdWxsICYmIGRvY2tlciBjb21wb3NlIHVwIC1kCnNlcnZpY2VzOgogIHZpdWNvcmU6CiAgICBpbWFnZTogZ2hjci5pby9ldmVudHNicmljaC92aXVjb3JlOmJldGEKICAgIGNvbnRhaW5lcl9uYW1lOiB2aXVjb3JlCiAgICByZXN0YXJ0OiB1bmxlc3Mtc3RvcHBlZAogICAgcG9ydHM6CiAgICAgIC0gIjgwODA6ODA4MCIKICAgICAgIyBIVFRQUyBpbSBIZWltbmV0eiAoVmVyd2FsdHVuZyDihpIgSFRUUFMpIOKAkyBsw6R1ZnQgZXJzdCwgd2VubiBkb3J0IGVpbmdlc2NoYWx0ZXQKICAgICAgLSAiODQ0Mzo4NDQzIgogICAgICAjIEZlcm56dWdyaWZmIMO8YmVyIFdpcmVHdWFyZCAoVmVyd2FsdHVuZyDihpIgRmVybnp1Z3JpZmYpOyBpbSBSb3V0ZXIgVURQIDUxODIwIGF1ZiBkaWVzZW4gUmVjaG5lciB3ZWl0ZXJsZWl0ZW4KICAgICAgLSAiNTE4MjA6NTE4MjAvdWRwIgogICAgIyBIw6RydHVuZyAoTTQpOiBWaXVDb3JlIHNlbGJzdCBsw6R1ZnQgYWxzIEJlbnV0emVyIOKAnm5vZGXigJwgb2huZSBTb25kZXJyZWNodGU7IGRpZSBSZWNodGUgdW50ZW4gYnJhdWNodCBudXIgZGVyCiAgICAjIFN0YXJ0IChEYXRlbm9yZG5lciDDvGJlcmdlYmVuLCBCZW51dHplciB3ZWNoc2VsbikgdW5kIGRlciBXaXJlR3VhcmQtSGVsZmVyIChORVRfQURNSU4sIE5FVF9SQVcpLgogICAgIyBTY2hyZWliZ2VzY2jDvHR6dGVzIERhdGVpc3lzdGVtIOKAkyBnZXNjaHJpZWJlbiB3aXJkIG51ciBpbiAvZGF0YSB1bmQgL3RtcC4KICAgIHNlY3VyaXR5X29wdDoKICAgICAgLSBuby1uZXctcHJpdmlsZWdlczp0cnVlCiAgICBjYXBfZHJvcDoKICAgICAgLSBBTEwKICAgIGNhcF9hZGQ6CiAgICAgIC0gQ0hPV04KICAgICAgLSBEQUNfT1ZFUlJJREUKICAgICAgLSBGT1dORVIKICAgICAgLSBTRVRVSUQKICAgICAgLSBTRVRHSUQKICAgICAgLSBORVRfQURNSU4KICAgICAgLSBORVRfUkFXCiAgICByZWFkX29ubHk6IHRydWUKICAgIHRtcGZzOgogICAgICAtIC90bXAKICAgIHN5c2N0bHM6CiAgICAgIC0gbmV0LmlwdjQuaXBfZm9yd2FyZD0xCiAgICB2b2x1bWVzOgogICAgICAtIC4vZGF0YTovZGF0YQogICAgICAjIEhhcmR3YXJlLcOcYmVyd2FjaHVuZyAoVmVyd2FsdHVuZyDihpIgU3lzdGVtKTogTmV0endlcmsgZGVzIGdhbnplbiBHZXLDpHRzIHN0YXR0IG51ciBkZXMgQ29udGFpbmVycwogICAgICAtIC9wcm9jOi9ob3N0L3Byb2M6cm8KICAgIGVudmlyb25tZW50OgogICAgICBUWjogRXVyb3BlL0JlcmxpbgogICAgICAjIE9wdGlvbmFsIHN0YXR0IExvZ2luIGltIEFzc2lzdGVudGVuIChUb2tlbiB3aXJkIG5pZSBnZXNwZWljaGVydCk6CiAgICAgICMgVklVQ09SRV9IQV9VUkw6IGh0dHA6Ly9ob21lYXNzaXN0YW50LmxvY2FsOjgxMjMKICAgICAgIyBWSVVDT1JFX0hBX1RPS0VOOiA8TG9uZy1MaXZlZC1Ub2tlbj4KCiAgIyBVcGRhdGUtSGVsZmVyOiBoYXQgWnVncmlmZiBhdWYgRG9ja2VyLCBpc3QgYWJlciB2b24gYXXDn2VuIG5pY2h0IGVycmVpY2hiYXIuCiAgIyBWaXVDb3JlIGxlZ3QgbnVyIGVpbmVuIEF1ZnRyYWcgKFZlcnNpb25zbnVtbWVyKSBpbiBkYXRhL3VwZGF0ZSBhYjsgZGVyIEhlbGZlciBsw6RkdCBkYXMgSW1hZ2UsCiAgIyBzdGFydGV0IFZpdUNvcmUgbmV1IHVuZCBrZWhydCB6dXIgYWx0ZW4gVmVyc2lvbiB6dXLDvGNrLCBmYWxscyBkaWUgbmV1ZSBuaWNodCBzYXViZXIgc3RhcnRldC4KICB1cGRhdGVyOgogICAgaW1hZ2U6IGRvY2tlcjoyOS1jbGkKICAgIGNvbnRhaW5lcl9uYW1lOiB2aXVjb3JlLXVwZGF0ZXIKICAgIHJlc3RhcnQ6IHVubGVzcy1zdG9wcGVkCiAgICBlbnRyeXBvaW50OiBbInNoIiwgIi91cGRhdGVyLnNoIl0KICAgIGNvbmZpZ3M6CiAgICAgIC0gc291cmNlOiB1cGRhdGVyCiAgICAgICAgdGFyZ2V0OiAvdXBkYXRlci5zaAogICAgIyBIw6RydHVuZyAoTTUpOiBrZWluZSBSZWNodGUtRXJ3ZWl0ZXJ1bmcsIG51ciBTY2hyZWlicmVjaHRlIGbDvHIgZGVuIGdlbWVpbnNhbWVuIE9yZG5lciBkYXRhL3VwZGF0ZQogICAgc2VjdXJpdHlfb3B0OgogICAgICAtIG5vLW5ldy1wcml2aWxlZ2VzOnRydWUKICAgIGNhcF9kcm9wOgogICAgICAtIEFMTAogICAgY2FwX2FkZDoKICAgICAgLSBEQUNfT1ZFUlJJREUKICAgICAgLSBGT1dORVIKICAgIHZvbHVtZXM6CiAgICAgIC0gL3Zhci9ydW4vZG9ja2VyLnNvY2s6L3Zhci9ydW4vZG9ja2VyLnNvY2sKICAgICAgLSAuL2RhdGEvdXBkYXRlOi91cGRhdGUKICAgICAgLSAuOi9jb21wb3NlOnJvCiAgICBlbnZpcm9ubWVudDoKICAgICAgVFo6IEV1cm9wZS9CZXJsaW4KICAgICAgVklVQ09SRV9DT05UQUlORVI6IHZpdWNvcmUKICAgICAgIyBFcmxhdWJ0ZSBVcGRhdGUtUXVlbGxlbiBhdcOfZXIgZGVtIG9mZml6aWVsbGVuIEltYWdlIHVuZCBkZW0gZ2VyYWRlIGxhdWZlbmRlbiAoTGVlcnplaWNoZW4tZ2V0cmVubnQpLAogICAgICAjIHouIEIuIGVpbiBlaWdlbmVyIFNwaWVnZWw6IHJlZ2lzdHJ5LmV4YW1wbGUuZGUvdml1Y29yZS4gQWxsZXMgYW5kZXJlIGxlaG50IGRlciBIZWxmZXIgYWIuCiAgICAgIFZJVUNPUkVfVVBEQVRFX1FVRUxMRU46ICIiCgogICMgLS0tLS0tLS0tLSBPcHRpb25hbDogQXV0b21hdGlvbmVuIChWZXJ3YWx0dW5nIOKGkiBBdXRvbWF0aW9uZW4pIC0tLS0tLS0tLS0KICAjIE5vZGUtUkVEIChBcGFjaGUtMi4wKTogICBkb2NrZXIgY29tcG9zZSAtLXByb2ZpbGUgbm9kZXJlZCB1cCAtZCAgIOKGkiBodHRwOi8vPHJlY2huZXI+OjE4ODAKICAjICAgT2huZSBOT0RFUkVEX1BBU1NXT1JEX0hBU0ggaXN0IGRlciBFZGl0b3IgbnVyIGxlc2JhciAoc2llaGUgZG9ja2VyL25vZGVyZWQvc2V0dGluZ3MuanMpLgogIG5vZGVyZWQ6CiAgICBpbWFnZTogbm9kZXJlZC9ub2RlLXJlZDoke05PREVSRURfVkVSU0lPTjotNC4xLjE4LTIyfQogICAgY29udGFpbmVyX25hbWU6IHZpdWNvcmUtbm9kZXJlZAogICAgcHJvZmlsZXM6IFtub2RlcmVkXQogICAgcmVzdGFydDogdW5sZXNzLXN0b3BwZWQKICAgIHBvcnRzOgogICAgICAtICIxODgwOjE4ODAiCiAgICB2b2x1bWVzOgogICAgICAtIC4vZGF0YS1ub2RlcmVkOi9kYXRhCiAgICAgIC0gLi9kb2NrZXIvbm9kZXJlZC9zZXR0aW5ncy5qczovZGF0YS9zZXR0aW5ncy5qczpybwogICAgZW52aXJvbm1lbnQ6CiAgICAgIFRaOiBFdXJvcGUvQmVybGluCiAgICAgIE5PREVSRURfVVNFUjogJHtOT0RFUkVEX1VTRVI6LWFkbWlufQogICAgICBOT0RFUkVEX1BBU1NXT1JEX0hBU0g6ICR7Tk9ERVJFRF9QQVNTV09SRF9IQVNIOi19CiAgICAgIE5PREVfUkVEX0NSRURFTlRJQUxfU0VDUkVUOiAke05PREVfUkVEX0NSRURFTlRJQUxfU0VDUkVUOi19CgogICMgbjhuIENvbW11bml0eSBFZGl0aW9uIChTdXN0YWluYWJsZSBVc2UgTGljZW5zZSDigJMga29zdGVubG9zIGbDvHIgZWlnZW5lL2ludGVybmUgTnV0enVuZzsgbmljaHQgVGVpbCB2b24gVml1Q29yZSwKICAjIGRhcyBvZmZpemllbGxlIEltYWdlIHdpcmQgZXJzdCBiZWltIFN0YXJ0IGdlbGFkZW4pOiAgIGRvY2tlciBjb21wb3NlIC0tcHJvZmlsZSBuOG4gdXAgLWQgICDihpIgaHR0cDovLzxyZWNobmVyPjo1Njc4CiAgIyAgIEJlaW0gZXJzdGVuIEF1ZnJ1ZiBzb2ZvcnQgZGFzIEJlc2l0emVyLUtvbnRvIGFubGVnZW4uCiAgbjhuOgogICAgaW1hZ2U6IG44bmlvL244bjoke044Tl9WRVJTSU9OOi1zdGFibGV9CiAgICBjb250YWluZXJfbmFtZTogdml1Y29yZS1uOG4KICAgIHByb2ZpbGVzOiBbbjhuXQogICAgcmVzdGFydDogdW5sZXNzLXN0b3BwZWQKICAgIHBvcnRzOgogICAgICAtICI1Njc4OjU2NzgiCiAgICB2b2x1bWVzOgogICAgICAtIC4vZGF0YS1uOG46L2hvbWUvbm9kZS8ubjhuCiAgICBlbnZpcm9ubWVudDoKICAgICAgVFo6IEV1cm9wZS9CZXJsaW4KICAgICAgR0VORVJJQ19USU1FWk9ORTogRXVyb3BlL0JlcmxpbgogICAgICBOOE5fSE9TVDogJHtOOE5fSE9TVDotbG9jYWxob3N0fQogICAgICBOOE5fUE9SVDogNTY3OAogICAgICBOOE5fUFJPVE9DT0w6IGh0dHAKICAgICAgV0VCSE9PS19VUkw6ICR7TjhOX1dFQkhPT0tfVVJMOi19CiAgICAgICMgWnVncmlmZiBpbSBIZWltbmV0eiDDvGJlciBodHRwIChvaG5lIFRMUykKICAgICAgTjhOX1NFQ1VSRV9DT09LSUU6ICJmYWxzZSIKICAgICAgTjhOX0RJQUdOT1NUSUNTX0VOQUJMRUQ6ICJmYWxzZSIKICAgICAgTjhOX1ZFUlNJT05fTk9USUZJQ0FUSU9OU19FTkFCTEVEOiAidHJ1ZSIKICAgICAgTjhOX1JVTk5FUlNfRU5BQkxFRDogInRydWUiCiAgICAgIE44Tl9FTkZPUkNFX1NFVFRJTkdTX0ZJTEVfUEVSTUlTU0lPTlM6ICJ0cnVlIgoKY29uZmlnczoKICB1cGRhdGVyOgogICAgY29udGVudDogfAogICAgICBEPS91cGRhdGU7IEM9JCR7VklVQ09SRV9DT05UQUlORVI6LXZpdWNvcmV9OyBWPSIiCiAgICAgIG1rZGlyIC1wICQkRAogICAgICBsb2coKSB7IGVjaG8gIiQkKGRhdGUgJyslRiAlVCcpICQkKiIgPj4gJCREL2xvZy50eHQ7IGVjaG8gIiQkKiI7IH0KICAgICAgc3QoKSB7IHByaW50ZiAneyJzdGF0ZSI6IiVzIiwidGV4dCI6IiVzIiwidmVyc2lvbiI6IiVzIiwiYXQiOiVzfVxuJyAiJCQxIiAiJCQyIiAiJCRWIiAiJCQoZGF0ZSArJXMpIiA+ICQkRC9zdGF0dXMudG1wICYmIG12ICQkRC9zdGF0dXMudG1wICQkRC9zdGF0dXMuanNvbjsgbG9nICIkJDE6ICQkMiI7IH0KICAgICAgbGJsKCkgeyBkb2NrZXIgaW5zcGVjdCAtZiAie3tpbmRleCAuQ29uZmlnLkxhYmVscyBcIiQkMVwifX0iICQkQzsgfQogICAgICBoZWFsdGgoKSB7IGRvY2tlciBpbnNwZWN0IC1mICd7e2lmIC5TdGF0ZS5IZWFsdGh9fXt7LlN0YXRlLkhlYWx0aC5TdGF0dXN9fXt7ZWxzZX19e3suU3RhdGUuU3RhdHVzfX17e2VuZH19JyAkJEMgMj4vZGV2L251bGw7IH0KICAgICAgY29tcG9zZSgpIHsgZG9ja2VyIGNvbXBvc2UgLXAgIiQkUCIgLS1wcm9qZWN0LWRpcmVjdG9yeSAiJCRXRCIgJCRGSUxFUyAiJCRAIiA+PiAkJEQvbG9nLnR4dCAyPiYxOyB9CiAgICAgIHJvbGxiYWNrKCkgewogICAgICAgIHN0IGzDpHVmdCAiJCQxIOKAkyBrZWhyZSB6dXIgdm9yaGVyaWdlbiBWZXJzaW9uIHp1csO8Y2sg4oCmIgogICAgICAgIGRvY2tlciB0YWcgdml1Y29yZS12b3JoZXI6bGF0ZXN0ICIkJElNRyIKICAgICAgICBpZiBjb21wb3NlIHVwIC1kIC0tbm8tZGVwcyAtLXB1bGwgbmV2ZXIgIiQkU1ZDIjsgdGhlbiBzdCB6dXLDvGNrICIkJDEg4oCTIGRpZSB2b3JoZXJpZ2UgVmVyc2lvbiBsw6R1ZnQgd2llZGVyLiI7IGVsc2Ugc3QgZmVobGVyICIkJDEg4oCTIFp1csO8Y2t3ZWNoc2VsbiBmZWhsZ2VzY2hsYWdlbiwgYml0dGUgdm9uIEhhbmQgcHLDvGZlbi4iOyBmaQogICAgICB9CiAgICAgIHVwZGF0ZSgpIHsKICAgICAgICBJTUc9JCQoZG9ja2VyIGluc3BlY3QgLWYgJ3t7LkNvbmZpZy5JbWFnZX19JyAkJEMpIHx8IHsgc3QgZmVobGVyICJDb250YWluZXIgJCRDIG5pY2h0IGdlZnVuZGVuIjsgcmV0dXJuOyB9CiAgICAgICAgT0xEPSQkKGRvY2tlciBpbnNwZWN0IC1mICd7ey5JbWFnZX19JyAkJEMpOyBSRVBPPSQke1NSQzotJCR7SU1HJToqfX0KICAgICAgICAjIE51ciBiZWthbm50ZSBRdWVsbGVuOiBvZmZpemllbGxlcyBJbWFnZSwgZGFzIGxhdWZlbmRlIEltYWdlIG9kZXIgYXVzZHLDvGNrbGljaCBlcmxhdWJ0ZSAoVklVQ09SRV9VUERBVEVfUVVFTExFTikKICAgICAgICBjYXNlICIgZ2hjci5pby9ldmVudHNicmljaC92aXVjb3JlICQke0lNRyU6Kn0gJCR7VklVQ09SRV9VUERBVEVfUVVFTExFTjotfSAiIGluCiAgICAgICAgICAqIiAkJFJFUE8gIiopIDs7CiAgICAgICAgICAqKSBzdCBmZWhsZXIgIlVwZGF0ZS1RdWVsbGUgJCRSRVBPIGlzdCBuaWNodCBlcmxhdWJ0IChWSVVDT1JFX1VQREFURV9RVUVMTEVOIGluIGNvbXBvc2UueWFtbCkiOyByZXR1cm4gOzsKICAgICAgICBlc2FjCiAgICAgICAgUD0kJChsYmwgY29tLmRvY2tlci5jb21wb3NlLnByb2plY3QpOyBXRD0kJChsYmwgY29tLmRvY2tlci5jb21wb3NlLnByb2plY3Qud29ya2luZ19kaXIpOyBTVkM9JCQobGJsIGNvbS5kb2NrZXIuY29tcG9zZS5zZXJ2aWNlKQogICAgICAgIFsgLW4gIiQkUCIgXSB8fCB7IHN0IGZlaGxlciAiVml1Q29yZSBsw6R1ZnQgbmljaHQgw7xiZXIgRG9ja2VyIENvbXBvc2Ug4oCTIGJpdHRlIHZvbiBIYW5kIGFrdHVhbGlzaWVyZW4iOyByZXR1cm47IH0KICAgICAgICBGSUxFUz0iIjsgZm9yIGYgaW4gJCQobGJsIGNvbS5kb2NrZXIuY29tcG9zZS5wcm9qZWN0LmNvbmZpZ19maWxlcyB8IHRyICwgJyAnKTsgZG8gRklMRVM9IiQkRklMRVMgLWYgL2NvbXBvc2UvJCR7ZiMkJFdEL30iOyBkb25lCiAgICAgICAgWyAtZiAvY29tcG9zZS8uZW52IF0gJiYgRklMRVM9IiQkRklMRVMgLS1lbnYtZmlsZSAvY29tcG9zZS8uZW52IgogICAgICAgIHN0IGzDpHVmdCAiTGFkZSBWaXVDb3JlICQkViBoZXJ1bnRlciDigKYiCiAgICAgICAgVD0vdG1wL2RvY2tlcmxvZ2luOyBta2RpciAtcCAkJFQKICAgICAgICBpZiBbIC1mICQkRC9hdXRoIF07IHRoZW4KICAgICAgICAgIEg9JCQoc2VkIC1uIDFwICQkRC9hdXRoKTsgVT0kJChzZWQgLW4gMnAgJCREL2F1dGgpCiAgICAgICAgICBzZWQgLW4gM3AgJCREL2F1dGggfCBET0NLRVJfQ09ORklHPSQkVCBkb2NrZXIgbG9naW4gIiQkSCIgLXUgIiQkVSIgLS1wYXNzd29yZC1zdGRpbiA+PiAkJEQvbG9nLnR4dCAyPiYxIHx8IHsgcm0gLWYgJCREL2F1dGggJCRUL2NvbmZpZy5qc29uOyBzdCBmZWhsZXIgIkFubWVsZHVuZyBhbiAkJEggYWJnZWxlaG50IOKAkyBUb2tlbiBwcsO8ZmVuIjsgcmV0dXJuOyB9CiAgICAgICAgICBybSAtZiAkJEQvYXV0aAogICAgICAgIGZpCiAgICAgICAgRE9DS0VSX0NPTkZJRz0kJFQgZG9ja2VyIHB1bGwgLXEgIiQkUkVQTzokJFYiID4+ICQkRC9sb2cudHh0IDI+JjEgfHwgeyBybSAtZiAkJFQvY29uZmlnLmpzb247IHN0IGZlaGxlciAiRG93bmxvYWQgdm9uICQkUkVQTzokJFYgZmVobGdlc2NobGFnZW4iOyByZXR1cm47IH0KICAgICAgICBybSAtZiAkJFQvY29uZmlnLmpzb24KICAgICAgICBkb2NrZXIgdGFnICIkJE9MRCIgdml1Y29yZS12b3JoZXI6bGF0ZXN0ICYmIGRvY2tlciB0YWcgIiQkUkVQTzokJFYiICIkJElNRyIKICAgICAgICBzdCBsw6R1ZnQgIlN0YXJ0ZSBWaXVDb3JlICQkViDigKYiCiAgICAgICAgY29tcG9zZSB1cCAtZCAtLW5vLWRlcHMgLS1wdWxsIG5ldmVyICIkJFNWQyIgfHwgeyByb2xsYmFjayAiTmV1c3RhcnQgZmVobGdlc2NobGFnZW4iOyByZXR1cm47IH0KICAgICAgICBpPTA7IHdoaWxlIFsgJCRpIC1sdCAzNiBdOyBkbyBzbGVlcCA1OyBpPSQkKChpKzEpKTsgaD0kJChoZWFsdGgpCiAgICAgICAgICBbICIkJGgiID0gaGVhbHRoeSBdICYmIHsgc3QgZmVydGlnICJWaXVDb3JlICQkViBsw6R1ZnQuIjsgcmV0dXJuOyB9CiAgICAgICAgICBbICIkJGgiID0gdW5oZWFsdGh5IF0gJiYgYnJlYWsKICAgICAgICBkb25lCiAgICAgICAgcm9sbGJhY2sgIlZpdUNvcmUgJCRWIGlzdCBuaWNodCBzYXViZXIgZ2VzdGFydGV0IgogICAgICB9CiAgICAgIGxvZyAiVXBkYXRlLUhlbGZlciBnZXN0YXJ0ZXQiCiAgICAgIHdoaWxlIDo7IGRvCiAgICAgICAgZGF0ZSArJXMgPiAkJEQvaGVscGVyLmFsaXZlCiAgICAgICAgaWYgWyAtZiAkJEQvcmVxdWVzdCBdOyB0aGVuCiAgICAgICAgICByZWFkIC1yIFYgU1JDIDwgJCREL3JlcXVlc3Q7IHJtIC1mICQkRC9yZXF1ZXN0CiAgICAgICAgICBlY2hvICIkJFNSQyIgfCBncmVwIC1FcSAnXihbYS16MC05Li1dKyg6WzAtOV0rKT8oL1thLXowLTkuXy1dKykrKT8kJCcgfHwgU1JDPSItIgogICAgICAgICAgaWYgWyAiJCRTUkMiICE9ICItIiBdICYmIGVjaG8gIiQkViIgfCBncmVwIC1FcSAnXlswLTldK1wuWzAtOV0rXC5bMC05XSsoLVswLTlBLVphLXouXSspPyQkJzsgdGhlbiB1cGRhdGU7IGVsc2UgVj0iIjsgcm0gLWYgJCREL2F1dGg7IHN0IGZlaGxlciAiVW5nw7xsdGlnZXIgQXVmdHJhZyI7IGZpCiAgICAgICAgICB0YWlsIC1uIDMwMCAkJEQvbG9nLnR4dCA+ICQkRC9sb2cudG1wICYmIG12ICQkRC9sb2cudG1wICQkRC9sb2cudHh0CiAgICAgICAgZmkKICAgICAgICBzbGVlcCA1CiAgICAgIGRvbmUK' | base64 -d > "$DIR/compose.yaml"
  [ "$PORT" = 8080 ] || sed -i "s/\"8080:8080\"/\"$PORT:8080\"/" "$DIR/compose.yaml"
fi
cd "$DIR"
# Ältere Installationen: HTTPS-Port (seit 0.77) in compose.yaml nachtragen
if ! grep -q ':8443"' compose.yaml; then
  sed -i 's/^\( *\)- "\([0-9]*\):8080"$/&\n\1- "8443:8443"/' compose.yaml && say "HTTPS-Port 8443 in compose.yaml ergänzt"
fi

# ---------- Starten ----------
say "Lade ViuCore herunter (kann ein paar Minuten dauern) …"
if ! $DOCKER compose pull viucore updater; then
  echo
  echo "Das Image konnte nicht geladen werden. Ist es nicht öffentlich, einmalig anmelden:"
  echo "   $DOCKER login ghcr.io -u <GitHub-Benutzer>      (als Passwort ein Token mit „read:packages“)"
  echo "und das Skript danach erneut starten."
  exit 1
fi
$DOCKER compose up -d viucore updater

say "Warte, bis ViuCore bereit ist …"
for i in $(seq 1 60); do
  curl -fsS "http://localhost:$PORT/api/health" >/dev/null 2>&1 && break
  sleep 2
done
curl -fsS "http://localhost:$PORT/api/health" >/dev/null 2>&1 || die "ViuCore antwortet nicht – Protokoll ansehen: cd $DIR && $DOCKER compose logs viucore"

# IP-Adresse für den Hinweis: die Adresse, über die der Rechner ins Netz geht (nicht die von Docker, 172.17.x).
# `hostname -I` gibt es nicht überall (z. B. Alpine) – nichts davon darf zum Abbruch führen.
IP=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src"){print $(i+1); exit}}' || true)
[ -n "$IP" ] || IP=$(hostname -I 2>/dev/null | tr ' ' '\n' | grep -Ev '^(172\.(1[7-9]|2[0-9]|3[01])\.|127\.|$)' | head -1 || true)
# Läuft das Skript selbst in einem Container, kennt es Adresse und Port des Rechners nicht
IM_CONTAINER=0; [ -f /.dockerenv ] || [ -f /run/.containerenv ] && IM_CONTAINER=1 && IP=""
echo
farbe 121; echo "  ✓ ViuCore läuft.${N}"
echo
if [ "$UPDATE" = 1 ]; then
  echo "  Aktualisiert. Weiter wie gewohnt unter  http://${IP:-<rechner>}:$PORT"
else
  echo "  Jetzt im Browser öffnen:   ${B}http://${IP:-<IP-des-Rechners>}:$PORT${N}"
  [ "$IM_CONTAINER" = 1 ] && echo "  (Installiert in einem Container – Adresse und weitergeleiteten Port des Gastgebers verwenden.)"
  echo "  Der Einrichtungs-Assistent führt dich durch Konto, Home Assistant, Räume und Tablets."
  # Einrichtungscode (legt ViuCore beim ersten Start an) – groß anzeigen, wird beim ersten Konto abgefragt
  i=0; while [ ! -s "$DIR/data/einrichtungscode.txt" ] && [ $i -lt 20 ]; do sleep 1; i=$((i+1)); done
  CODE=$(tr -d ' \r\n' < "$DIR/data/einrichtungscode.txt" 2>/dev/null || true)
  echo
  if [ -n "$CODE" ]; then
    farbe 141; echo "  ╭────────────────────────────────────────╮"
    echo "  │  ${N}Einrichtungscode:  ${B}$(echo "$CODE" | cut -c1-4)-$(echo "$CODE" | cut -c5-8)${N}$(farbe 141)          │"
    echo "  ╰────────────────────────────────────────╯${N}"
    echo "  Den Code fragt der Assistent beim Anlegen des ersten Kontos ab."
  else
    echo "  Einrichtungscode: steht gleich im Protokoll:  $DOCKER logs viucore 2>&1 | grep Einrichtungscode"
  fi
fi
echo
echo "  Daten liegen in:           $DIR/data"
echo "  Updates später:            Verwaltung → Updates (oder: bash install.sh --update)"
echo
