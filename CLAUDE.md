# Wskazówki dla Claude

## Skille headroom i ponytail (zasada dla wszystkich projektów Pawła)

- **ponytail**: przy każdym zadaniu programistycznym (pisanie, poprawki, refaktoryzacja, przegląd kodu) użyj skilla `ponytail`: najmniejsza kompletna zmiana, bez kodu „na zapas”.
- **headroom**: zanim przeczytasz duży plik, log albo plik z danymi (długie specyfikacje, logi z budowania, duże JSON/CSV), użyj skilla `headroom` (albo `headroom:peek`) i czytaj tylko potrzebne fragmenty.
- Jeśli któregoś skilla nie ma w sesji, napisz o tym Pawłowi jednym zdaniem i pracuj według tych samych zasad.
- Nowy projekt Pawła: dodaj tę sekcję do jego CLAUDE.md od razu na start.

## Emulator Pixel 8 (wspólny dla wszystkich projektów)

Na komputerze Pawła działa jeden emulator Pixel 8, z którego korzysta kilka projektów naraz. Żeby sesje sobie nie przeszkadzały, emulatora używa się przez kolejkę:

1. Zanim zainstalujesz, uruchomisz aplikację albo zrobisz zrzut ekranu, zajmij emulator:
   `bash scripts/emulator-kolejka.sh zajmij`
   Komenda czeka w kolejce (do 8 minut). Jeśli skończy się kodem 2, emulator nadal jest zajęty: uruchom ją ponownie w ciągu 3 minut, żeby nie stracić miejsca w kolejce. W międzyczasie rób rzeczy, które nie wymagają emulatora (kod, testy, build).
2. Gdy skończysz pracę z emulatorem, przywróć ustawienia, które zmieniłeś (np. tryb nocny, pasek nawigacji), i zwolnij go:
   `bash scripts/emulator-kolejka.sh zwolnij`
3. Kto ma emulator i kto czeka: `bash scripts/emulator-kolejka.sh stan`

Hooki w `.claude/settings.json` pilnują tego automatycznie: komenda `adb`, `emulator`, `gradlew install...` albo `cap run` zostanie zablokowana, jeśli emulator ma inny projekt, a na koniec każdej odpowiedzi emulator jest zwalniany. Blokada nieużywana przez 20 minut wygasa sama. Nie używaj `wymus`, chyba że Paweł o to poprosi.

Skrypt jest taki sam we wszystkich repozytoriach (sportfamily, activity-hub, pilka-ladowanie, tennis-tracker, Tennis-Together, pzt-rankingi-source). Zmieniając go, zmień wszystkie kopie naraz, bo dzielą ten sam katalog blokady `~/.emulator-kolejka`.

## GitHub Actions: oszczędnie (zasada dla wszystkich projektów Pawła)

W grudniu 2026 wyczerpał się darmowy limit GitHub Actions w repo prywatnych konta pmesznik (odnawia się co miesiąc). Paweł nie płaci za GitHub, konto nie ma karty. Repo prywatne budujemy na komputerze Pawła skryptem `scripts\wydaj.ps1`. To repo jest publiczne, a w repo publicznych standardowe runnery GitHuba są darmowe, więc Actions tu działa.

**Zasada Pawła (1.01.2027):** wszystko, co się da, budujemy i wydajemy na komputerze Pawła. GitHub Actions tylko wyjątkowo, gdy komputer jest niedostępny, i zawsze po wyraźnej zgodzie Pawła: zanim uruchomisz workflow, przywrócisz automatyczne uruchamianie albo dodasz nowy workflow, zapytaj go wprost i poczekaj na „tak”. Jedna zgoda dotyczy jednego uruchomienia.

- APK buduje workflow `android-debug-apk.yml` po każdym pushu na main (wydanie debug-vN i stały link debug-latest, który musi zostać). Klucz wydawniczy jest w sekretach repo, a jego kopia na komputerze Pawła w folderze `tennis-together-klucz-podpisu`.
- Nie przenoś tego repo do prywatnych bez zgody Pawła: wtedy każda kompilacja zacznie zużywać płatny limit.
- Nie dodawaj workflowów na macOS i nie zapisuj artefaktów przebiegu, jeśli plik i tak trafia do wydania.
- Wydania: aktualna wersja i 2 starsze jako zapas (sortowanie po published_at, nigdy po created_at).
- Żadnych płatnych pakietów ani budżetów GitHub.
