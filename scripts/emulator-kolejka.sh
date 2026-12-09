#!/usr/bin/env bash
# Kolejka do wspolnego emulatora Android (Pixel 8).
# Wszystkie projekty na tym komputerze uzywaja tego samego katalogu blokady,
# wiec tylko jedna sesja naraz moze instalowac i uruchamiac aplikacje.
#
# Uzycie (z katalogu repo):
#   bash scripts/emulator-kolejka.sh zajmij    czeka w kolejce i zajmuje emulator
#   bash scripts/emulator-kolejka.sh zwolnij   oddaje emulator nastepnemu w kolejce
#   bash scripts/emulator-kolejka.sh stan      pokazuje, kto ma emulator i kto czeka
#   bash scripts/emulator-kolejka.sh wymus     zabiera blokade (tylko na prosbe Pawla)
# Hooki Claude Code (.claude/settings.json):
#   hook-przed   przed komenda Bash: komendy adb/emulator tylko dla wlasciciela
#   hook-koniec  po zakonczeniu odpowiedzi: zwalnia emulator
#
# Ustawienia (zmienne srodowiskowe, zwykle niepotrzebne):
#   EMU_KOLEJKA_DIR   katalog blokady (domyslnie ~/.emulator-kolejka)
#   EMU_KTO           nazwa wlasciciela (domyslnie nazwa folderu repo)
#   EMU_MARTWA_MIN    po ilu minutach bez uzycia blokada jest martwa (20)
#   EMU_CZEKAJ_SEK    ile najdluzej czeka jedno "zajmij" (480, limit komendy Bash)
# Wersja protokolu: 1 (kopie w roznych repo musza byc zgodne)

set -u

DIR="${EMU_KOLEJKA_DIR:-$HOME/.emulator-kolejka}"
LOCK="$DIR/blokada"
QUEUE="$DIR/kolejka"
MARTWA=$(( ${EMU_MARTWA_MIN:-20} * 60 ))
CZEKAJ="${EMU_CZEKAJ_SEK:-480}"
BILET_MARTWY=180   # bilet w kolejce bez odswiezenia przez 3 min = sesja przestala czekac

kto_domyslny() {
  local top
  # wspolny katalog .git, zeby worktree tego samego repo mialo te sama nazwe
  local g
  g=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || g=""
  if [ -n "$g" ]; then basename "$(dirname "$g")"; else basename "$PWD"; fi
}
KTO="${EMU_KTO:-$(kto_domyslny)}"
KTO="${KTO//[^A-Za-z0-9._-]/_}"

teraz() { date +%s; }
mkdir -p "$QUEUE"

wlasciciel() { cat "$LOCK/kto" 2>/dev/null; }
ostatnio() { cat "$LOCK/ostatnio" 2>/dev/null || echo 0; }
od_kiedy() { cat "$LOCK/od" 2>/dev/null || echo 0; }

czas_ludzki() { date -d "@$1" '+%H:%M' 2>/dev/null || date -r "$1" '+%H:%M' 2>/dev/null || echo "$1"; }

odswiez() { teraz > "$LOCK/ostatnio"; }

usun_martwa_blokade() {
  [ -d "$LOCK" ] || return 0
  local o; o=$(ostatnio)
  if [ $(( $(teraz) - o )) -gt "$MARTWA" ]; then
    echo "Martwa blokada ($(wlasciciel), nieuzywana od $(czas_ludzki "$o")), usuwam." >&2
    rm -rf "$LOCK"
  fi
}

usun_martwe_bilety() {
  local f t
  for f in "$QUEUE"/*; do
    [ -f "$f" ] || continue
    t=$(cat "$f" 2>/dev/null || echo 0)
    [ $(( $(teraz) - t )) -gt "$BILET_MARTWY" ] && rm -f "$f"
  done
}

moj_bilet() {
  local f
  for f in "$QUEUE"/*__"$KTO"; do [ -f "$f" ] && { echo "$f"; return; }; done
}

pierwszy_bilet() { ls "$QUEUE" 2>/dev/null | sort | head -n1; }

sprobuj_wziac() {
  if mkdir "$LOCK" 2>/dev/null; then
    echo "$KTO" > "$LOCK/kto"; teraz > "$LOCK/od"; odswiez
    return 0
  fi
  return 1
}

cmd_stan() {
  usun_martwa_blokade; usun_martwe_bilety
  if [ -d "$LOCK" ]; then
    echo "Emulator zajety przez: $(wlasciciel) (od $(czas_ludzki "$(od_kiedy)"), ostatnio uzyty $(czas_ludzki "$(ostatnio)"))"
  else
    echo "Emulator wolny."
  fi
  local n=0 f
  for f in $(ls "$QUEUE" 2>/dev/null | sort); do n=$((n+1)); echo "  w kolejce $n: ${f#*__}"; done
  [ $n -eq 0 ] && echo "  kolejka pusta"
  return 0
}

cmd_zajmij() {
  usun_martwa_blokade
  if [ "$(wlasciciel)" = "$KTO" ]; then odswiez; echo "Emulator juz jest Twoj ($KTO)."; return 0; fi
  local bilet start
  bilet=$(moj_bilet)
  if [ -z "$bilet" ]; then
    bilet="$QUEUE/$(teraz)_$$__$KTO"
  fi
  teraz > "$bilet"
  start=$(teraz)
  local komunikat=""
  while :; do
    teraz > "$bilet"
    usun_martwa_blokade; usun_martwe_bilety
    teraz > "$bilet"
    if [ "$(pierwszy_bilet)" = "$(basename "$bilet")" ] && sprobuj_wziac; then
      rm -f "$bilet"
      echo "Emulator zajety przez $KTO. Pamietaj: bash scripts/emulator-kolejka.sh zwolnij"
      return 0
    fi
    local info="czeka: $KTO, emulator ma: $(wlasciciel || true), przed Toba: $(( $(ls "$QUEUE" | sort | grep -n -F "$(basename "$bilet")" | cut -d: -f1) - 1 ))"
    [ "$info" != "$komunikat" ] && { echo "$info"; komunikat="$info"; }
    if [ $(( $(teraz) - start )) -ge "$CZEKAJ" ]; then
      echo "Nadal w kolejce. Uruchom 'zajmij' ponownie w ciagu 3 minut, zeby nie stracic miejsca." >&2
      return 2
    fi
    sleep 5
  done
}

cmd_zwolnij() {
  if [ -d "$LOCK" ] && [ "$(wlasciciel)" = "$KTO" ]; then
    rm -rf "$LOCK"; echo "Emulator zwolniony przez $KTO."
  else
    echo "Nie masz emulatora ($KTO), nic do zwolnienia."
  fi
  local b; b=$(moj_bilet); [ -n "$b" ] && rm -f "$b"
  return 0
}

cmd_wymus() {
  rm -rf "$LOCK"; echo "Blokada usunieta na sile."
}

# Hook PreToolUse: dane z Claude Code przychodza na stdin jako JSON.
cmd_hook_przed() {
  local dane komenda
  dane=$(cat)
  # wyciagamy tylko pole command (nie sciezki z JSON-a)
  komenda=$(printf '%s' "$dane" | tr '\n' ' ' | grep -o '"command"[[:space:]]*:[[:space:]]*".*' | sed -E 's/^"command"[[:space:]]*:[[:space:]]*"//; s/([^\\])"[[:space:]]*[,}].*/\1/')
  [ -z "$komenda" ] && exit 0
  printf '%s' "$komenda" | grep -q 'emulator-kolejka' && exit 0
  if ! printf '%s' "$komenda" | grep -qiE '(^|[^A-Za-z0-9_-])(adb|emulator)(\.exe)?([^A-Za-z0-9_-]|$)|install(Debug|Release|Demo)|connected(Android|Debug)?(Test|Check)|cap(acitor)? run|tauri android (dev|run)|uninstallAll'; then
    exit 0
  fi
  usun_martwa_blokade
  if [ "$(wlasciciel)" = "$KTO" ]; then odswiez; exit 0; fi
  usun_martwe_bilety
  if [ ! -d "$LOCK" ] && [ -z "$(pierwszy_bilet)" ] && sprobuj_wziac; then
    echo "Emulator byl wolny, zajety automatycznie przez $KTO." >&2
    exit 0
  fi
  echo "Emulator Pixel 8 jest zajety przez inny projekt: $(wlasciciel). Nie uzywaj go teraz. Uruchom 'bash scripts/emulator-kolejka.sh zajmij' (czeka w kolejce), a potem powtorz te komende. W tym czasie mozesz robic prace, ktore nie wymagaja emulatora." >&2
  exit 2
}

cmd_hook_koniec() {
  cat > /dev/null 2>&1 || true
  if [ -d "$LOCK" ] && [ "$(wlasciciel)" = "$KTO" ]; then rm -rf "$LOCK"; fi
  local b; b=$(moj_bilet); [ -n "$b" ] && rm -f "$b"
  exit 0
}

case "${1:-stan}" in
  zajmij) cmd_zajmij ;;
  zwolnij) cmd_zwolnij ;;
  stan) cmd_stan ;;
  wymus) cmd_wymus ;;
  hook-przed) cmd_hook_przed ;;
  hook-koniec) cmd_hook_koniec ;;
  *) echo "Nieznana komenda: $1 (zajmij, zwolnij, stan, wymus)" >&2; exit 1 ;;
esac
