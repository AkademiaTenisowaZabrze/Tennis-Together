# Wskazówki dla Claude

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
