-- Fist of Zamon :: Tłumaczenia (PL -> EN). Teksty w kodzie są po polsku; przy języku angielskim
-- FOZ.T() podmienia całe teksty (EXACT) i fragmenty (PHRASE, od najdłuższych).
local ADDON, FOZ = ...

local EXACT = {
    ["Gildia"] = "Guild", ["Oficer"] = "Officer", ["Ogłoszenie"] = "Announce", ["OGŁOSZENIE"] = "ANNOUNCEMENT", ["Nowa sesja"] = "New session", ["Wybierz co najmniej jedną rolę (Tank / Heal / DPS)."] = "Choose at least one role (Tank / Heal / DPS).", ["Twoja rola (zaznacz; dual spec = dwie role):"] = "Your role (tick; dual spec = two roles):", ["Rola dodatkowa:"] = "Alt role:", ["Brak"] = "None", ["Odebrane prośby: "] = "Requests received: ", ["Zaproszeni:"] = "Invited:", ["Zaproszeni"] = "Invited", ["Wszyscy w gildii"] = "Whole guild", ["Wybrane osoby"] = "Selected people", ["Zaproś na wydarzenie"] = "Invite to event", ["prywatne"] = "private", ["Gotowe"] = "Done", ["Maksymalnie 25 zaproszonych osób."] = "At most 25 invited people.", ["Odśwież dane"] = "Refresh data", ["Dane od"] = "Data from", ["brak danych"] = "no data", ["Poproszono gildię o statystyki PvP - dane pojawią się w ciągu kilku sekund."] = "Asked the guild for PvP stats - data will appear within a few seconds.", ["Statystyki PvP"] = "PvP statistics", ["Gracze"] = "Players", ["Gildie"] = "Guilds", ["Sortuj: Zabójstwa (HK)"] = "Sort: Kills (HK)", ["Sortuj: Wygrane BG"] = "Sort: BG wins", ["Sortuj: % wygranych"] = "Sort: Win %", ["Sortuj: Zgony"] = "Sort: Deaths", ["Wygrane BG"] = "BG wins", ["Przegrane BG"] = "BG losses", ["% wygr."] = "Win %", ["Zgony"] = "Deaths", ["Zabójstwa"] = "Kills", ["Pola bitew naszej gildii"] = "Our guild's battlegrounds", ["Statystyki zapisują się u każdego gracza z addonem (HK, wyniki pól bitew, zgony w trybie PvP). Gildie przeciwników: tylko zabójstwa, przy których miałeś zabitego wroga w celu."] = "Stats are recorded by each player with the addon (HK, battleground results, deaths while PvP-flagged). Enemy guilds: only kills where you had the slain enemy targeted.", ["Sortuj: Postać (A-Z)"] = "Sort: Character (A-Z)", ["Sortuj: Prof. 1"] = "Sort: Prof. 1", ["Sortuj: Prof. 2"] = "Sort: Prof. 2", ["Sortuj: Cooking"] = "Sort: Cooking", ["Sortuj: First Aid"] = "Sort: First Aid", ["Sortuj: Fishing"] = "Sort: Fishing", ["Sortuj: Wybrana profesja"] = "Sort: Selected profession", ["Akceptuj"] = "Accept", ["Odrzuć"] = "Decline", ["Zaakceptowano prośbę"] = "Request accepted", ["Odrzucono prośbę"] = "Request declined", ["Nie masz prawa zapraszania do gildii."] = "You do not have permission to invite to the guild.", ["Nie udało się dołączyć do kanału próśb. Spróbuj ponownie za chwilę lub napisz do oficera gildii."] = "Could not join the request channel. Try again shortly or message a guild officer.", ["Zaproś do gildii"] = "Invite to guild", ["prosi o dołączenie do gildii."] = "asks to join the guild.", ["Prośba o zaproszenie"] = "Invite request", ["Wszystkie"] = "All", ["Poproś o wykonanie"] = "Request crafting", ["Prośba o wykonanie"] = "Crafting request", ["Zaznacz recepturę i rzemieślnika z listy."] = "Select a recipe and crafter from the list.", ["Wysłano prośbę do "] = "Request sent to ", [" jest offline - spróbuj później."] = " is offline - try again later.", ["Prośba została już wysłana."] = "Request already sent.", ["To Twoja receptura."] = "That is your own recipe.", ["Okno nowych wydarzeń"] = "New events window", ["Rola"] = "Role", ["Klasa"] = "Class", ["Rola:"] = "Role:", ["Nie wybrano"] = "Not set", ["Rola: "] = "Role: ", ["Wydarzenie"] = "Event", ["Nowe wydarzenia gildii"] = "New guild events", ["Otwórz wydarzenia"] = "Open events", ["Linki z czatu (najedź kursorem, aby podejrzeć przedmiot):"] = "Chat links (hover to preview an item):", ["Linki widać w pasku nad polem wpisywania."] = "Links are shown in the bar above the input box.",
    ["Wyślij"] = "Send", ["Zapisz"] = "Save", ["Anuluj"] = "Cancel", ["Zamknij"] = "Close", ["Tak"] = "Yes", ["Nie"] = "No",
    ["Może"] = "Maybe", ["Zapisani"] = "Signed up", ["Nieobecni"] = "Absent", ["Wypisz"] = "Remove", ["Edytuj"] = "Edit",
    ["Rajd"] = "Raid", ["Dungeon"] = "Dungeon", ["Spotkanie"] = "Meeting", ["Inne"] = "Other",
    ["Tytuł:"] = "Title:", ["Opis:"] = "Description:", ["Typ:"] = "Type:", ["Imię:"] = "Name:", ["Status:"] = "Status:",
    ["Notatka:"] = "Note:", ["Ilość:"] = "Amount:", ["Twoja rola:"] = "Your role:", ["Poziom od/do:"] = "Level from/to:",
    ["Dungeony"] = "Dungeons", ["Wydarzenia"] = "Events", ["Czat gildii"] = "Guild chat", ["Rzemiosło"] = "Professions",
    ["Skarbiec"] = "Treasury", ["Mapa i PvP"] = "Map & PvP", ["Rankingi"] = "Rankings", ["Rekrutacja"] = "Recruitment",
    ["Ustawienia"] = "Settings", ["Przedmioty"] = "Items", ["Wpłaty"] = "Deposits", ["Prośby"] = "Requests",
    ["Zrobione"] = "Done", ["Odrzuć"] = "Reject", ["Akceptuj"] = "Accept", ["Zaproś"] = "Invite", ["Wycofaj"] = "Withdraw",
    ["Nowy"] = "New", ["Zaproszony"] = "Invited", ["Przyjęty"] = "Accepted", ["Odrzucony"] = "Rejected",
    ["Kandydaci"] = "Candidates", ["Usuń"] = "Delete", ["Postać"] = "Character", ["Imię"] = "Name", ["Klasa"] = "Class",
    ["Ranga"] = "Rank", ["Szept"] = "Whisper", ["Awansuj"] = "Promote", ["Degraduj"] = "Demote",
    ["Gotowanie"] = "Cooking", ["Pierwsza pomoc"] = "First Aid", ["Wędkarstwo"] = "Fishing",
    ["Prof. 1"] = "Prof. 1", ["Prof. 2"] = "Prof. 2", ["Wszystkie profesje"] = "All professions", ["Wszystkie banki"] = "All banks",
    ["Przeciągnij: przesuń przycisk"] = "Drag: move button", ["Lewy klik: otwórz okno"] = "Left click: open window",
    ["Prawy klik: ustawienia"] = "Right click: settings", ["Mój profil"] = "My profile", ["Zapisz profil"] = "Save profile",
    ["Tryb banku"] = "Bank mode", ["Tylko online"] = "Online only", ["Nieaktywni 30+ dni"] = "Inactive 30+ days",
    ["Lvl"] = "Lvl", ["dziś"] = "today", ["Tank"] = "Tank", ["Healer"] = "Healer",
    ["Wybierz kanał"] = "Choose channel", ["Wyślij na kanał"] = "Send to channel", ["Kopiuj czat"] = "Copy chat",
    ["Ten tydzień"] = "This week", ["Poprzedni tydzień"] = "Last week", ["Brak miejsc"] = "No free slots",
    ["Mój"] = "My", ["Tak."] = "Yes.", ["Nowe wydarzenie"] = "New event", ["Zapisz się"] = "Sign up", ["Nie będzie"] = "Won't attend",
    ["Usuń wydarzenie"] = "Delete event", ["Zaproś do grupy"] = "Invite to group", ["Zaproś do gildii"] = "Invite to guild",
    ["Usuń z gildii"] = "Remove from guild", ["Dodaj / zapisz"] = "Add / save", ["Zaznacz wszystko"] = "Select all",
    ["Poproś o zaproszenie do gildii"] = "Request a guild invite", ["Poproś o przedmiot"] = "Request an item",
    ["Utwórz listing grupy"] = "Create group listing", ["Zamknij listing"] = "Close listing", ["Odśwież ogłoszenie"] = "Refresh announcement",
    ["Dodaj do kalendarza gry"] = "Add to in-game calendar", ["Wydarzenie gildii"] = "Guild event",
    ["Przycisk przy minimapie"] = "Minimap button", ["Dźwięki powiadomień"] = "Notification sounds",
    ["Powiadomienia o poziomach"] = "Level-up notifications", ["Powiadomienia o wzmiankach"] = "Mention notifications",
    ["Alerty PvP"] = "PvP alerts", ["Nakładka rankingu"] = "Ranking overlay", ["Udostępniam lokalizację"] = "Share my location",
    ["Ta postać jest bankiem gildii"] = "This character is a guild bank",
    ["Auto-zapraszanie na prośbę"] = "Auto-invite on request",
    ["Pinezki na mapie świata"] = "World map pins", ["Rola"] = "Role", ["Nowa"] = "New",
}

local PHRASE = {
    -- Core / ogólne
    { "Komendy: /foz (okno), /foz ranking, /foz mapa, /foz ustawienia, /foz overlay", "Commands: /foz (window), /foz ranking, /foz mapa (map), /foz ustawienia (settings), /foz overlay" },
    { "Gildia Fist of Zamon przyjmuje nowych graczy! Napisz do mnie szept.", "The Fist of Zamon guild is recruiting! Whisper me." },
    { "wczytana. Wpisz |cffffd100/foz|r, aby otworzyć okno.", "loaded. Type |cffffd100/foz|r to open the window." },
    { "Ten addon działa tylko dla członków gildii Fist of Zamon. Wpisz |cffffd100/foz|r, aby poprosić o zaproszenie.", "This addon only works for members of the Fist of Zamon guild. Type |cffffd100/foz|r to request an invite." },
    { "Ten addon jest przeznaczony wyłącznie dla członków gildii Fist of Zamon.\n\nKliknij przycisk poniżej, aby poprosić o zaproszenie — jeśli oficer gildii jest online, dostaniesz je automatycznie. Możesz też napisać do oficera gildii.", "This addon is for members of the Fist of Zamon guild only.\n\nClick the button below to request an invite - if a guild officer is online, you will receive it automatically. You can also whisper a guild officer." },
    { "Prośba została już wysłana. Poczekaj chwilę na zaproszenie do gildii.", "The request has already been sent. Please wait a moment for the guild invite." },
    { "Wysłano prośbę o zaproszenie do gildii. Jeśli oficer jest online, zaproszenie pojawi się w ciągu chwili — zaakceptuj je.", "Guild invite request sent. If an officer is online, the invite will arrive shortly - accept it." },
    { "prosi o dołączenie do gildii — wysłano zaproszenie.", "asks to join the guild - invite sent." },
    { "Prośba o zaproszenie", "Invite request" },
    { "Błąd modułu:", "Module error:" }, { "Błąd synchronizacji:", "Sync error:" }, { "Błąd przycisku:", "Button error:" },
    { "Błąd wiadomości ", "Message error " }, { "Błąd (", "Error (" },
    { "przed chwilą", "just now" }, { " min temu", " min ago" }, { " godz. temu", " h ago" }, { " dni temu", " days ago" },
    { "dla wszystkich", "everyone" }, { "wersja", "version" },
    -- Czat
    { "Wpisz wiadomość i naciśnij Enter. Shift+klik wstawia link do przedmiotu. Tekst czatu można zaznaczyć myszą i skopiować Ctrl+C. Wzmianka: @Nazwa.", "Type a message and press Enter. Shift+click inserts an item link. You can select chat text with the mouse and copy it with Ctrl+C. Mention: @Name." },
    { "Zaznacz tekst i naciśnij Ctrl+C. Wklej w przeglądarce Ctrl+V.", "Select text and press Ctrl+C. Paste in your browser with Ctrl+V." },
    { "Wpisz treść ogłoszenia w polu czatu.", "Type the announcement text in the chat box." },
    { "Kopiowanie tekstu", "Copy text" }, { "Wzmianka od ", "Mention from " }, { "Ogłoszenie gildii", "Guild announcement" },
    { "OGŁOSZENIE od ", "ANNOUNCEMENT from " },
    -- Bank
    { "Dane o zawartości zależą od ostatniej wizyty banku w banku i mogą być nieaktualne.", "Contents depend on the bank character's last visit to the bank and may be outdated." },
    { "Ostatnie wpłaty (historia może być niepełna — zapisują ją tylko postacie-banki z addonem):", "Recent deposits (history may be incomplete - only bank characters with the addon record it):" },
    { "Prośby o przedmioty do tej postaci (tylko dla postaci-banku):", "Item requests for this character (bank characters only):" },
    { "Brak danych. Postać-bank musi otworzyć bank z włączonym addonem.", "No data. A bank character must open the bank with the addon enabled." },
    { "Wysłano prośbę do dostępnych bankierów gildii.", "Request sent to the available guild bankers." },
    { " jest offline — prośba nie dotrze. Spróbuj, gdy będzie online.", " is offline - the request will not arrive. Try when they are online." },
    { "Wysłano prośbę do ", "Request sent to " }, { "Wybierz przedmiot z listy.", "Select an item from the list." },
    { "Szukaj przedmiotu...", "Search item..." }, { "Zapisano wpłatę: ", "Deposit recorded: " }, { "Prośba o przedmiot", "Item request" },
    { " zrealizował Twoją prośbę: ", " fulfilled your request: " }, { " odrzucił prośbę: ", " rejected the request: " }, { " prosi o ", " requests " },
    { "Ta postać jest bankiem gildii", "This character is a guild bank" }, { "Bank gildii", "Guild bank" },
    { "brak wpłat", "no deposits" }, { "Od początku:", "All time:" }, { "razem ", "total " }, { "Banki: ", "Banks: " },
    -- Dungeony
    { "Inny / własny dungeon (opisz w notatce)", "Other / custom dungeon (describe in note)" },
    { "Nowa grupa: ", "New group: " }, { " prowadzi ", " leads " }, { ". Zobacz zakładkę Dungeony.", ". See the Dungeons tab." },
    { "Grupa: 1 Tank, 1 Healer, 3 DPS. Zapisy trafiają do Ciebie jako szept addonu.", "Group: 1 Tank, 1 Healer, 3 DPS. Sign-ups reach you as addon whispers." },
    { "Rola, którą wybrałeś, jest już zajęta w grupie ", "The role you chose is already taken in group " },
    { "Wybierz grupę z listy, aby się zapisać.", "Select a group from the list to sign up." },
    { "Dostępne grupy gildii", "Available guild groups" }, { "Dungeon: nowy zapis", "Dungeon: new sign-up" },
    { " zapisał się jako ", " signed up as " }, { "Zapis zaakceptowany", "Sign-up accepted" }, { " przyjął Cię do ", " accepted you into " },
    { ". Oczekuj zaproszenia do grupy.", ". Expect a group invite." }, { "Zapis odrzucony", "Sign-up rejected" },
    { " odrzucił Twój zapis (", " rejected your sign-up (" }, { "Zapisano do grupy ", "Signed up to group " }, { " jako ", " as " },
    { "Moja grupa: ", "My group: " }, { "Moja grupa", "My group" }, { "Utwórz własną grupę", "Create your own group" },
    { "Brak wolnych miejsc dla roli ", "No free slots for role " }, { "(zaakceptowany)", "(accepted)" }, { "(oczekuje)", "(pending)" },
    { "(odrzucony)", "(rejected)" }, { "(brak miejsc)", "(no slots)" }, { "Zapisz się do ", "Sign up to " }, { "Poziom ", "Level " },
    { "Ty: ", "You: " },
    -- Wydarzenia
    { "Nadchodzące wydarzenia (czas lokalny)", "Upcoming events (local time)" },
    { "Zły format daty. Użyj RRRR-MM-DD, np. 2026-12-24.", "Wrong date format. Use YYYY-MM-DD, e.g. 2026-12-24." },
    { "Zły format godziny. Użyj GG:MM, np. 20:30.", "Wrong time format. Use HH:MM, e.g. 20:30." },
    { "Nieprawidłowa data lub godzina.", "Invalid date or time." }, { "Nieprawidłowa data.", "Invalid date." },
    { "Podaj tytuł wydarzenia.", "Enter an event title." },
    { "Twoja ranga nie ma prawa tworzenia wydarzeń.", "Your rank is not allowed to create events." },
    { "Edycja nie zmienia już utworzonego wpisu w kalendarzu gry - zmień go ręcznie w kalendarzu.", "Editing does not change the entry already created in the game calendar - change it manually there." },
    { "Nie udało się dodać do kalendarza gry:", "Could not add to the game calendar:" },
    { " (wydarzenie jest w addonie).", " (the event is in the addon)." }, { "Dodano do kalendarza gry (", "Added to the game calendar (" },
    { "kalendarz gry niedostępny", "game calendar unavailable" }, { "wydarzenie gildii", "guild event" }, { "wydarzenie własne", "personal event" },
    { "błąd API kalendarza", "calendar API error" }, { "za godzinę", "in one hour" }, { "za 10 minut", "in 10 minutes" },
    { "właśnie się zaczyna!", "is starting now!" }, { "Przypomnienie: ", "Reminder: " }, { "Wydarzenie ", "Event " },
    { "Usunąć wydarzenie '", "Delete event '" }, { "Data (RRRR-MM-DD):", "Date (YYYY-MM-DD):" }, { "Godzina (GG:MM):", "Time (HH:MM):" },
    { "Organizator: ", "Organizer: " }, { "brak opisu", "no description" }, { "Wybierz wydarzenie z listy.", "Select an event from the list." },
    { "Nowe wydarzenie", "New event" },
    { "Zaktualizowano wpis w kalendarzu gry.", "Game calendar entry updated." },
    { "Nie znaleziono wpisu w kalendarzu gry do zaktualizowania", "Game calendar entry to update was not found" },
    { " (zmień go ręcznie lub usuń i utwórz wydarzenie od nowa).", " (change it manually or delete and recreate the event)." },
    { "Usunięto wpis z kalendarza gry.", "Game calendar entry deleted." },
    { "Nie znaleziono wpisu w kalendarzu gry - usuń go ręcznie, jeśli istnieje.", "Game calendar entry not found - delete it manually if it exists." },
    { "TAK|r", "YES|r" }, { "NIE|r", "NO|r" }, { "przyjęty", "accepted" }, { "dziś", "today" },
    -- Mapa
    { "Wykryto Twoją warstwę (porównanie z innymi w tej samej strefie).", "Your layer was detected (compared with others in the same zone)." },
    { "Warstwa: zaznacz lub najedź kursorem na dowolnego potwora/NPC, aby ją wykryć. Wynik to tylko porównanie 'ta sama / inna'.", "Layer: target or hover any monster/NPC to detect it. The result is only a 'same / different' comparison." },
    { "Członkowie gildii, którzy udostępniają lokalizację", "Guild members sharing their location" },
    { "Alerty PvP (ostatnie 5 minut)", "PvP alerts (last 5 minutes)" }, { "Wysłano alert PvP do gildii.", "PvP alert sent to the guild." },
    { "Potrzebna pomoc!", "Help needed!" }, { "Wróg w pobliżu!", "Enemy nearby!" }, { "Zbiórka tutaj!", "Rally here!" }, { "Atak na naszych!", "Our people are under attack!" },
    { "Udostępniam lokalizację", "Share my location" }, { "ta sama warstwa", "same layer" }, { "inna warstwa", "different layer" },
    { "Pinezki na mapie świata", "World map pins" }, { "Alerty PvP", "PvP alerts" },
    -- Profesje
    { "Wpisz nazwę receptury, zaznacz wynik i kliknij „Poproś o wykonanie\".", "Type a recipe name, select a result and click \"Request crafting\"." },
    { "Receptury i poziomy pojawiają się, gdy gracz z addonem otworzy okno profesji lub zaloguje się.", "Recipes and skill levels appear when a player with the addon opens a profession window or logs in." },
    { "Wyniki wyszukiwania receptur:", "Recipe search results:" }, { "Szukaj receptury...", "Search recipe..." },
    { "Dostępna jest nowsza wersja addonu (", "A newer addon version is available (" }, { "). Poproś oficera o aktualizację.", "). Ask an officer for the update." },
    -- Rankingi
    { "Przy równym poziomie kolejność jest alfabetyczna (gra nie udostępnia doświadczenia innych graczy).\nWpłaty są grupowane wg postaci main (jeśli gracz ją ustawił) i obejmują tylko zarejestrowane wpłaty.", "At equal level the order is alphabetical (the game does not expose other players' experience).\nDeposits are grouped by main character (if the player set one) and include only recorded deposits." },
    { "Twoja ranga nie ma dostępu do nakładki (ustawia Mistrz Gildii).", "Your rank has no access to the overlay (set by the Guild Master)." },
    { "TOP 5 — poziom", "TOP 5 - level" }, { "TOP 5 — wpłaty", "TOP 5 - deposits" }, { "Wpłaty:", "Deposits:" }, { "brak danych", "no data" },
    { "Nakładka na ekranie", "On-screen overlay" },
    -- Rekrutacja
    { "Wysyłanie wymaga Twojego kliknięcia (ograniczenie gry).", "Sending requires your click (game restriction)." },
    { "Dane kandydatów synchronizują się tylko między oficerami (kanał oficerski).", "Candidate data syncs between officers only (officer channel)." },
    { "Wybierz kanał, na który wysłać wiadomość.", "Choose the channel to send the message to." },
    { "Wiadomość rekrutacyjna:", "Recruitment message:" },
    -- Skład
    { "Awans w gildii!", "Guild level-up!" }, { " osiągnął poziom ", " reached level " }, { "Szukaj gracza...", "Search player..." },
    { "Lokacja / ostatnio", "Location / last seen" }, { "Awansować ", "Promote " }, { "Zdegradować ", "Demote " }, { "Usunąć ", "Remove " },
    { " z gildii?", " from the guild?" }, { "Wybierz gracza z listy.", "Select a player from the list." },
    { "Ranga: ", "Rank: " }, { "Lokacja: ", "Location: " }, { "Ostatnio: ", "Last seen: " },
    { "Notatka oficera: ", "Officer note: " }, { "Notatka: ", "Note: " }, { "Postać poboczna (alt) gracza: ", "Alt character of: " },
    { "Główna postać (main).", "Main character." }, { "Alty: ", "Alts: " }, { "O mnie:", "About me:" },
    { "Brak danych addonu (gracz nie używa Fist of Zamon).", "No addon data (player does not use Fist of Zamon)." },
    { "(* = alt, szczegóły po kliknięciu)", "(* = alt, details on click)" },
    -- Ustawienia
    { "Zostaw puste, jeśli to Twój main.", "Leave empty if this is your main." }, { "Postać główna (main):", "Main character:" },
    { "O mnie (widoczne dla gildii):", "About me (visible to the guild):" },
    { "Profil zapisany i wysłany do gildii.", "Profile saved and sent to the guild." },
    { "Wygląd i powiadomienia", "Appearance & notifications" }, { "Skala interfejsu:", "Interface scale:" },
    { "Tryb banku: ta postać zapisuje wpłaty z handlu/poczty i migawkę ekwipunku oraz przyjmuje prośby o przedmioty.", "Bank mode: this character records trade/mail deposits and an inventory snapshot, and receives item requests." },
    { "Uprawnienia rang (tylko Mistrz Gildii)", "Rank permissions (Guild Master only)" },
    { "Narzędzia oficerskie, wydarzenia, ogłoszenia, rekrutacja (rangi do):", "Officer tools, announcements, recruitment (ranks up to):" },
    { "Nakładka rankingu (rangi do):", "Ranking overlay (ranks up to):" },
    { "Obsługa próśb o przedmioty z banku (rangi do, max 2):", "Handling bank item requests (ranks up to, max 2):" },
    { "Tworzenie wydarzeń w kalendarzu (rangi do):", "Creating calendar events (ranks up to):" },
    { " (wszyscy)", " (everyone)" },
    { "Uprawnienia działają w addonie i są wysyłane do wszystkich. Prawa w grze (zapraszanie, awans) nadal wyznacza ustawienie rang gildii.", "Permissions work in the addon and are sent to everyone. In-game rights (inviting, promoting) are still set by the guild rank settings." },
    { "Zmienia je Mistrz Gildii. Obecnie: oficerowie = rangi do ", "Changed by the Guild Master. Currently: officers = ranks up to " },
    { "Język / Language:", "Language:" },
    -- UI
    { "Zaznacz wszystko", "Select all" },
}
-- Dłuższe pojedyncze teksty działają też jako fragmenty (np. "Przycisk przy minimapie: TAK").
local SKIP = { ["Gildia"] = true, ["Oficer"] = true, ["Postać"] = true, ["Ranga"] = true, ["Dungeon"] = true, ["Dungeony"] = true }
for pl, en in pairs(EXACT) do
    if #pl >= 6 and not SKIP[pl] then PHRASE[#PHRASE + 1] = { pl, en } end
end
table.sort(PHRASE, function(a, b) return #a[1] > #b[1] end)

local cache, count = {}, 0
local function replacePlain(str, from, to)
    local out, pos = {}, 1
    while true do
        local s, e = str:find(from, pos, true)
        if not s then break end
        out[#out + 1] = str:sub(pos, s - 1)
        out[#out + 1] = to
        pos = e + 1
    end
    if pos == 1 then return str end
    out[#out + 1] = str:sub(pos)
    return table.concat(out)
end

function FOZ.T(s)
    if FOZ.lang ~= "en" or type(s) ~= "string" or s == "" then return s end
    local hit = cache[s]
    if hit then return hit end
    local r = EXACT[s]
    if not r then
        r = s
        for i = 1, #PHRASE do
            local p = PHRASE[i]
            if r:find(p[1], 1, true) then r = replacePlain(r, p[1], p[2]) end
        end
    end
    if count > 3000 then cache, count = {}, 0 end
    cache[s] = r
    count = count + 1
    return r
end

-- Podmienia SetText na tłumaczący (tylko dla napisów tego addonu; bez ingerencji w metatabelę Blizzarda).
function FOZ.WrapFs(fs)
    local orig = fs.SetText
    fs.SetText = function(self, t, ...) return orig(self, FOZ.T(t), ...) end
    return fs
end
