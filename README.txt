FIST OF ZAMON — addon gildii dla World of Warcraft: Forever

INSTALACJA
1. Rozpakuj folder "FistOfZamon" do:  <WoW Forever>\Interface\AddOns\
   (powinno być: Interface\AddOns\FistOfZamon\FistOfZamon.toc)
2. Uruchom grę, włącz addon na liście dodatków (Interface 16001).
3. Wpisz /foz  (albo kliknij ikonę przy minimapie).
   Komendy: /foz ranking, /foz mapa, /foz ustawienia, /foz overlay

WAŻNE
- Addon musi mieć zainstalowany każdy gracz, który ma z niego korzystać. Dane (profile,
  wydarzenia, grupy, lokalizacje) wymieniają się między graczami przez wiadomości addonu.
- Uprawnienia rang działają w samym addonie (ustawia je Mistrz Gildii w zakładce Ustawienia).
  To nie jest zabezpieczenie na poziomie serwera - prawa w grze nadal ustawia gildia.
- Kod nie był testowany w żywej grze (brak dostępu do klienta). Pierwsze uruchomienie: włącz
  wyświetlanie błędów Lua (/console scriptErrors 1) i zgłoś komunikaty, jeśli jakieś się pojawią.

ZMIANY 1.0.1
- Motyw: klasyczne okna WoW (ramka dialogowa, nagłówek z tytułem, przyciski i przycisk zamknięcia Blizzarda, panele w stylu podpowiedzi).
- Rzemiosło: tabela jak w oknie gildii - Postać | Prof. 1 | Prof. 2 | Gotowanie | Pierwsza pomoc | Wędkarstwo,
  z ikonami i kolorowanym poziomem (szary 0, czerwony <150, pomarańczowy 150-224, żółty 225+, zielony = maksimum).
  Wpisanie frazy w wyszukiwarkę przełącza na listę receptur.

ZMIANY 1.0.2
- Wydarzenia: pełne tworzenie (tytuł, data, godzina, opis, typ: Rajd/Dungeon/PvP/Spotkanie/Inne). Domyślnie może je tworzyć każdy
  członek gildii; Mistrz Gildii ogranicza to w Ustawienia -> "Tworzenie wydarzeń w kalendarzu (rangi do)".
- Synchronizacja z kalendarzem gry: nowe wydarzenie trafia też do kalendarza WoW (wydarzenie gildii z zapisami; gdy się nie da -
  wydarzenie własne). Przełącznik "Dodaj do kalendarza gry" w formularzu. Edycja nie zmienia już utworzonego wpisu w kalendarzu gry.
- Edytować/usuwać może autor wydarzenia i oficerowie. Godzina jest czasem lokalnym komputera.

ZMIANY 1.0.3
- Czat gildii: linki WWW (http://, https://, www.) są klikalne - klik otwiera okno z linkiem do skopiowania (Ctrl+C) i wklejenia w przeglądarce.
- Przycisk "Kopiuj czat" otwiera okno z całym tekstem czatu (bez kolorów) do zaznaczania i kopiowania.

ZMIANY 1.0.4
- Czat gildii: tekst można zaznaczać myszą i kopiować Ctrl+C (czat to pole tylko do odczytu; linki WWW są zwykłym, zaznaczalnym tekstem).
- Dostęp tylko dla członków gildii "Fist of Zamon": reszta widzi okno z informacją i przyciskiem "Poproś o zaproszenie do gildii".
  Prośba idzie niewidocznym kanałem addona; oficerowie i wyżej (ranga do poziomu "Narzędzia oficerskie" w Ustawieniach, z prawem zapraszania w grze i włączoną opcją) wysyłają zaproszenie
  automatycznie (limit: raz na 5 min na osobę). Opcjonalne szepty do wybranych postaci: lista FOZ.CONTACTS na początku Gate.lua.
- Język: przy pierwszym uruchomieniu okno wyboru English / Polski; zmiana w Ustawieniach ("Język / Language", przeładowuje interfejs).

ZMIANY 1.0.5
- Prośby o zaproszenie do gildii obsługują tylko oficerowie i wyżej (wg rangi z Ustawień) mający w grze prawo zapraszania.

ZMIANY 1.0.6
- Wydarzenia: edycja i usuwanie (autor i oficerowie) aktualizują także wpis w kalendarzu gry (szukany po tytule i godzinie).

ZMIANY 1.0.60
- Wydarzenia prywatne: przycisk "Zaproszeni:" w formularzu (do 25 osób z gildii, wyszukiwarka, [x]). Prywatne wydarzenie widzą tylko zaproszeni (znacznik [P]); wysyłane szeptem do zaproszonych online, reszta dostaje je przy synchronizacji. W kalendarzu gry tworzone jako wydarzenie osobiste z zaproszeniami.
- Okno prośby o zaproszenie: wybór roli ptaszkami (Tank/Heal/DPS, wymagana co najmniej jedna; dwie = dual spec). Oficer widzi role w oknie Akceptuj/Odrzuć, a po przyjęciu role są widoczne dla całej gildii.
- Rola dodatkowa (dual spec): Ustawienia -> "Rola dodatkowa". W składzie widać np. "Paladin H/D", filtr roli łapie obie role.
- Powiadomienia oficerów: prośba idzie kanałem oraz zapasowo szeptem do osób z gildii online (/who). Diagnostyka: /foz join pokazuje liczbę odebranych próśb.

ZMIANY 1.0.50
- Prośby o przedmioty ze skarbca obsługują tylko 3 rangi: Master Blaster, Officer, Officer Alt (powiadomienie i lista próśb); prosić może każdy członek gildii.
- Naprawa nazw dwuczłonowych: addon ustala pełną nazwę własnej postaci (np. "Sejlor Wariat") z echa własnej wiadomości i przenosi dane zapisane pod krótką nazwą. Likwiduje to duplikaty (np. w PvP i Rzemiośle), błędne rozpoznawanie własnych wiadomości oraz prośby o zaproszenie od graczy z dwuczłonowymi nazwami (nick brany teraz z nadawcy wiadomości).
- Statystyki PvP: przycisk "Odśwież dane" (prośba o statystyki do gildii), automatyczna prośba po otwarciu zakładki, licznik "Dane od X / Y", osoby bez danych widoczne na końcu listy. Statystyki widzisz tylko od graczy, którzy mają tę wersję addonu.
- Nowa zakładka "Statystyki PvP": widok "Gracze" (HK, wygrane/przegrane pola bitew, % wygranych, zgony; sortowanie listą rozwijaną) i widok "Gildie" (wyniki naszej gildii, gildie przeciwników, pola bitew).
- Rekrutacja: poprawiony układ przycisków (nie wychodzą poza ramkę).

ZMIANY 1.0.20
- Rzemiosło: lista rozwijana sortowania tabeli (postać A-Z, Prof. 1/2, Cooking, First Aid, Fishing, wybrana profesja - poziom malejąco).
- Prośby o zaproszenie wymagają akceptacji: Mistrz Gildii i oficerowie dostają okno z przyciskami "Akceptuj" / "Odrzuć" (kolejka, rozstrzygnięcie jednego oficera zamyka prośbę u pozostałych). Auto-zapraszanie jest teraz domyślnie WYŁĄCZONE (opcja w Ustawieniach).
- Skarbiec: prośby o przedmioty powiadamiają także oficerów (toast + wpis w czacie), nie tylko postacie-banki.
- Prośby o zaproszenie: ponawianie dołączania do kanału (do 12 s), druga wysyłka po 20 s, czytelny błąd gdy kanał niedostępny. Diagnostyka: /foz join (pokazuje stan kanału, rangę i prawo zapraszania).
- Prośby o zaproszenie: każdy oficer dostaje powiadomienie i wpis w czacie; gdy nie zaprasza automatycznie, pojawia się okno z przyciskiem "Zaproś do gildii". Addon sprawdza co 2 min, czy jest na kanale próśb.
- Skład: filtry Rola / Klasa / Ranga jako listy rozwijane.
- Rzemiosło: przy wyszukanej recepturze zaznacz wiersz i kliknij "Poproś o wykonanie" - szept do rzemieślnika + powiadomienie w jego addonie.
- Ustawienia: przełącznik "Okno nowych wydarzeń" (wyłączone = tylko wpisy w czacie po zalogowaniu).
- Wydarzenia: zapis z wybraną rolą (przycisk "Rola" w szczegółach wydarzenia: Tank/Heal/DPS), licznik ról zapisanych osób.
- Skład gildii: filtry Rola / Klasa / Ranga (klik = następna wartość, po ostatniej wraca do wszystkich).
- Rola gracza (Tank / Heal / DPS): wybór w Ustawieniach, widoczna dla gildii (skrót T/H/D przy klasie na liście składu, pełna nazwa w szczegółach).
- Tło okna głównego: grafika Hordy (Media/background.tga) z przezroczystością 50%.
- Ikona (minimapa, lista addonów): znak Hordy (Media/icon.tga).
- Okno wyboru języka i inne okna: teksty mieszczą się w ramkach (zawijanie, wyższe okna, krótsze kolumny tabel).
- Nowe wydarzenie: wpis "[Wydarzenie] ..." w czacie gry i w czacie gildii addonu. Osoby online dostają też powiadomienie,
  a osoby, które zalogują się później, okno "Nowe wydarzenia gildii" ok. 25 s po zalogowaniu (po synchronizacji).

ZMIANY 1.0.10
- Czat gildii: pod oknem czatu pasek z klikalnymi linkami (przedmioty itp.) - najechanie pokazuje podgląd,
  klik otwiera link, Shift+klik wstawia go do pola wpisywania.

ZMIANY 1.0.9
- Okno główne: panele szczegółów (Gildia, Wydarzenia) mieszczą się w obrysie okna.

ZMIANY 1.0.8
- Wydarzenia: pierwsze wydarzenie jest wybierane automatycznie, a przyciski Edytuj / Usuń widać
  dla oficerów, osób z prawem tworzenia wydarzeń i organizatora.
- Czat gildii: historia (do 200 wiadomości) zapisuje się między sesjami; po zalogowaniu widać
  separator "Nowa sesja". Wiadomości napisane, gdy byłeś offline, nie są dostępne dla addonów gry.

ZMIANY 1.0.7
- Tłumaczenie EN: pełniejsze pokrycie wszystkich zakładek i opcji (także teksty składane z fragmentów), TAK/NIE -> YES/NO, krótsza etykieta auto-zapraszania.
