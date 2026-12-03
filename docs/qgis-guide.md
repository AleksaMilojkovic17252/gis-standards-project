# QGIS uputstvo (opciono)

Kako standardni desktop GIS čita iste podatke koje koristi web aplikacija. QGIS **nije potreban za rad
aplikacije**.

**Pre početka**

- Servisi su pokrenuti i podaci učitani (`scripts/stack.sh up`, pa `scripts/data.sh all`, vidi
  [README](../README.md#brzo-pokretanje-ubuntu)).
- Testirano sa **QGIS 4.2.3**. Za SensorThings treba QGIS 3.36 ili noviji, a za EDR dodatak (deo 4)
  QGIS 4. QGIS iz Ubuntu-ovog repozitorijuma može biti stariji; aktuelni paketi su opisani u
  [uputstvu za instalaciju QGIS-a](https://qgis.org/resources/installation-guide/).
- Data Source Manager (**Ctrl+L**) ima karticu za svaki izvor koji se ovde koristi. Nazivi menija mogu
  se malo razlikovati između verzija.
- Projekat `testing_standards.qgz` u folderu projekta sadrži slojeve iz ovog testa. Očekuje
  podrazumevane portove (8090, 25432) i prijavu (`gis` / `changeme`). EDR slojevi su bili privremeni
  fajlovi, pa QGIS javlja da nisu dostupni; mogu se ukloniti.

| Deo | Standard / izvor | Podrška u QGIS-u |
|---|---|---|
| 1 | OGC API – Features (pygeoapi) | ugrađena |
| 2 | OGC SensorThings API (FROST) | ugrađena od verzije 3.36 |
| 3 | PostGIS / MobilityDB (vozovi) + Temporal Controller | ugrađena (PostGIS); MobilityDB tipove ne prepoznaje → pogledi (views) |
| 4 | OGC API – EDR (pygeoapi) | **nije u jezgru**; dodatak (plugin) treće strane kome trebaju tri male ispravke |

---

## 1. Pruge i stanice preko OGC API – Features

1. **Ctrl+L** → kartica **WFS / OGC API – Features** → **New**.
2. Name: `sandbox pygeoapi`, URL: `http://localhost:8090/ogc`. Version: ostaviti *Maximum* ili izabrati
   *OGC API – Features*. **OK**.
3. **Connect**. Prikazuje se pet kolekcija; koriste se `rail-lines`, `rail-stations` i `stations` (druge dve
   su za EDR, deo 4).
4. Izabrati `rail-lines` i `stations` → **Add**.

![Features kolekcije u Data Source Manager-u](img/qgis-01-features-connect.png)
![Pruge i meteorološke stanice na mapi](img/qgis-02-features-map.png)

Šta očekivati:
- Pruge se prikazuju na pravom mestu (bez zamene redosleda osa; pygeoapi kroz poglede vraća CRS84).
- `stations` dolazi iz FROST-a preko pygeoapi-ja: istih 17 stanica kao u delu 2.
- Straničenje: `rail-stations` ima 1.521 objekat; QGIS sam prati `next` linkove (podrazumevana
  veličina strane u pygeoapi-ju je 100).

## 2. Meteorološke stanice preko SensorThings API

1. **Ctrl+L** → kartica **SensorThings** → **New**.
2. Name: `sandbox FROST`, URL: `http://localhost:8090/sta/FROST-Server/v1.1`, autentifikacija: bez. **OK**.
3. Na ovoj kartici **nema dugmeta Connect**. Dva dugmeta sa kružnim strelicama pored **Entity type** i
   **Geometry type** šalju upit serveru; ako se obe liste popune bez greške, veza radi.
4. Entity type: **Locations**, geometry type: **Point**. Veličina strane (podrazumevano 200) i ograničenje
   broja objekata mogu ostati; QGIS prati FROST linkove za straničenje.
5. Opciono **Expansions** (prazna tabela dok se ne popuni, svaki red proširuje prethodni):
   - red 1: Entity **Things**
   - red 2: Entity **Datastreams**
   - red 3: Entity **Observations**, Limit `1`, Order By `phenomenonTime`, Sort Order opadajuće
   → poslednja vrednost svakog Datastream-a po stanici (kao trenutni prikaz u web aplikaciji).
6. Opciono **Filter** (polje na dnu), npr. `name eq 'Bregenz'`.
7. **Add**, pa otvoriti tabelu atributa.

![Dijalog za SensorThings vezu](img/qgis-03-sta-connect.png)
![SensorThings veza sa Locations i proširenjima Thing → Datastream → Observation](img/qgis-04-sta-table.png)

Šta očekivati:
- Dugmad za osvežavanje popunjavaju spiskove tipova entiteta (Things, Locations, Datastreams,
  Observations, …).
- Sa proširenjima tabela atributa spaja svaku stanicu sa njenim Datastream-ovima i poslednjim
  vrednostima.

## 3. Vozovi iz PostGIS / MobilityDB, animirani pomoću Temporal Controller-a

1. **Ctrl+L** → kartica **PostgreSQL** → **New**.
   - Name: `sandbox trains`, Host: `localhost`, Port: `25432`, Database: `trains`
   - Autentifikacija: korisnik i lozinka iz `.env` (`MOBILITYDB_USER`, `MOBILITYDB_PASSWORD`; podrazumevano
     `gis` / `changeme`).
   - Čekirati *Also list tables with no geometry* (nije obavezno, ali prikazuje MobilityDB tabele).
2. **Connect** i dodati:
   - `rail.lines`
   - `mdb.trips_paths` (pogled: putanja svake simulirane vožnje kao LineString, iz pojednostavljenih vožnji)
   - `postgis_points.positions_one_hour` (pogled: GPS tačke 12. novembra, 10:00–11:00 UTC, ~70.000 tačaka)
3. Samu tabelu `mdb.trips` QGIS ne ume da prikaže: kolona `trip` je MobilityDB tip `tgeompoint`,
   koji QGIS ne poznaje (prikazuje se bez geometrije ili kao nepoznat tip).
4. **Prvo kopirati u lokalni fajl:** desni klik na `positions_one_hour` → **Export → Save Features As…** →
   GeoPackage, dodati ga na mapu i ukloniti PostGIS sloj. U suprotnom QGIS ponovo šalje upit PostGIS-u
   za svaki kadar i mapa između kadrova ostaje prazna (treperenje).
5. **Animacija:** svojstva GeoPackage sloja → **Temporal** → uključiti **Dynamic temporal control** →
   konfiguracija *Single field with date/time* → polje `t` → **isključiti *Accumulate features over
   time*** (ako ostane uključeno, sve prethodne tačke ostaju vidljive i iscrtavaju trag) → *Event
   duration* 1 sekunda. Zatim **View → Panels → Temporal Controller** → **Animated temporal navigation**
   (dugme sa satom i play znakom, *ne* režim *Movie* sa filmskom trakom, koji prikazuje *Total frames* i
   ignoriše vreme sloja) → opseg 2026-11-12 10:00 – 11:00 UTC, korak 10 sekundi → ikonica zupčanika:
   4 kadra u sekundi → **Play**. Svaki kadar tada prikazuje ~10 GPS tačaka po vozu unutar svog
   10-sekundnog prozora.
6. **Stil po vozu:** **Symbology → Categorized** → Value `train_id` → **Classify** (jedna boja po vozu;
   jedan voz ima više vožnji dnevno). `trip_id` radi na isti način, ali daje jednu klasu po vožnji.
   Sa mnogo klasa boje se teško razlikuju, pa je bolje dodati oznaku sa `train_id`
   (**Labels → Single labels → Value `train_id`**) i ostaviti tačke u jednoj boji.
7. Razlika u odnosu na web aplikaciju: QGIS prikazuje **zabeležene tačke** za svaki vremenski prozor i
   ne interpolira između njih. Web aplikacija interpolira MF `tgsequence` (MobilityDB trajektoriju) za
   bilo koji trenutak, pa se njeni vozovi kreću glatko.

![PostgreSQL veza](img/qgis-05-postgis-connect.png)
![Putanje vožnji i tačke za jedan sat, označene po vožnji, korak od 1 sekunde](img/qgis-06-trains-paths.png)
![Temporal Controller pušta animaciju vozova, korak od 10 sekundi](img/qgis-07-temporal-controller.png)

Šta očekivati:
- Temporal Controller radi i nad celom tabelom `postgis_points.positions` (11,2 M redova), ali je svaki
  kadar novi upit nad bazom, pa je pogled za jedan sat mnogo udobniji. Kada je vremenska navigacija
  isključena, QGIS iscrtava svih 11,2 M tačaka.
- QGIS ne može direktno da animira MobilityDB trajektoriju; pogledi su zaobilazno rešenje. (Postoji
  dodatak treće strane za MobilityDB, „MOVE”, koji ovde nije testiran.)
- Vremena su u UTC-u.

## 4. EDR: stanice i INCA mreža

Jezgro QGIS-a **nema EDR klijent i ne može da otvori CoverageJSON**. Ovaj deo koristi dodatak treće
strane **„Environmental Data Retrieval”** (`edr_plugin`, verzija 1.1.0, QGIS 3.99–4.99).

> **Dodatak sa ovim serverom ne radi bez izmena.** Posle instalacije (korak 1) primeniti tri male
> ispravke iz [`qgis-edr-plugin-fixes.md`](qgis-edr-plugin-fixes.md) i restartovati QGIS.

1. **Plugins → Manage and Install Plugins** → pretražiti *Environmental Data Retrieval* → **Install**.
2. Otvoriti dodatak (traka sa alatkama ili meni **Plugins**). U **EDR Server connection** upisati
   `http://localhost:8090/ogc` kao *Server URL* → **Add**; kredencijali *No Authentication*; *Use POST
   request method* ostaviti neoznačeno.
3. **Collection**: padajuća lista prikazuje sve pygeoapi kolekcije po nazivu, uključujući i obične
   Features kolekcije. Samo dve su EDR:
   - **INCA gridded weather (EDR)** (`inca-grid`): tipovi upita `position`, `cube`; parametri `T2M`, `RH2M`, `RR`
   - **Weather stations (EDR)** (`stations-edr`): tipovi upita `items`, `locations`, `cube`, `area`;
     parametri su STA ObservedProperty ID-jevi (`1` temperatura vazduha, `5` padavine posle prvog
     učitavanja; spisak na
     `http://localhost:8090/sta/FROST-Server/v1.1/ObservedProperties?$select=id,name`). Dodatak ih
     prikazuje po nazivu.

   *Weather stations*, *Rail lines* i *Railway stations* su Features kolekcije i za njih je *Data query*
   prazan. *Instance* ostaje prazno za obe EDR kolekcije (instance nisu podešene).
4. Popuniti ostatak dijaloga odozgo nadole:
   - **Data query**: izabrati tip upita (vidi 5 i 6).
   - **Set spatial extent**: kliknuti i nacrtati na mapi (tačku za `position`, pravougaonik za `cube`,
     poligon za `area`). Sivo polje tada prikazuje geometriju.
   - **Output CRS** / **Output format**: izabrati CRS84 i CoverageJSON ako su ponuđeni. Ako padajuće
     liste ostanu prazne (pygeoapi ne dodaje `output_formats` ni `crs_details` u `data_queries` u
     metapodacima kolekcije), *Run query* i dalje radi.
   - **Parameters**: označiti jedan (temperaturu vazduha ili padavine).
   - **Temporal extent**: podrazumevano je *sada*. Postaviti **From** 2026-11-12 00:00 i **To**
     2026-11-12 23:00 (UTC; podaci pokrivaju period od 2026-11-04 do 2026-11-13). Koristiti pravi
     interval, jer jedan trenutak u pygeoapi 0.24.0 vraća 204.
   - **Vertical extent** / **Custom dimensions**: ne koriste se, ostaju sivi.
   - **Download directory** (na dnu, skrolovati): **Change** → izabrati folder, npr. `~/edr-downloads`.
   - **Run query** (samo učitava sloj) ili **Run and Save query** (čuva i upit za kasnije).
5. **inca-grid**: *position* u tački u Beču (oko 16.37, 48.21), zatim *cube* sa malim pravougaonikom
   oko Beča (oko 16.2–16.5 E, 48.1–48.3 N), oba sa `T2M`.
6. **stations-edr**: *locations* (izabrati stanicu ako ih dodatak prikazuje) sa padavinama, zatim *area*
   sa poligonom oko dela pruge.

![EDR dodatak sa sandbox serverom](img/qgis-08-edr-plugin.png)
![INCA kocka kod Beča u QGIS-u: jedan raster po satu, Temporal Controller u 15:00 UTC](img/qgis-09-edr-cube.png)

### Otkrivene greške dodatka

Detalji i ispravke su u [`qgis-edr-plugin-fixes.md`](qgis-edr-plugin-fixes.md).

1. Izbor EDR kolekcije ne uspeva (*Populating data query attributes failed*): pygeoapi šalje oznake
   parametara kao jezičke objekte (`{"en": "…"}`), što CoverageJSON dozvoljava, a dijalog očekuje tekst.
2. Učitavanje vremenske serije ne uspeva (*type object 'Type' has no attribute 'DateTime'*): greška
   dodatka pri prelasku na Qt 6.
3. Rezultati za `stations-edr` se ne učitavaju (*Missing `referencing` element in coverage collection*):
   dodatak gleda samo kolekciju, a pygeoapi stavlja `referencing` u svaki coverage.

![Greška EDR dodatka pre ispravke 1 (oznaka parametra kao jezički objekat)](img/qgis-10-edr-error.png)

---

## Rezultati testa

| Deo | Radi? | Napomene |
|---|---|---|
| 1 Features: rail-lines | da | Ugrađeni OGC API – Features provajder, bez problema. |
| 1 Features: stations (preko FROST-a) | da | Bez problema. |
| 1 Features: straničenje rail-stations | da | Bez problema. |
| 2 SensorThings: Locations / Things | da | Ugrađeni SensorThings provajder, bez problema. |
| 2 SensorThings: Observations, proširenja | da | Bez problema. |
| 3 PostGIS: trips_paths | da | Bez problema. |
| 3 Temporal Controller: jedan sat (70k tačaka) | da | Radi nakon kopiranja pogleda u GeoPackage, isključivanja *Accumulate* i korišćenja režima *Animated* (ne *Movie*). Prikazuje zabeležene tačke po prozoru od 10 s, bez interpolacije. |
| 3 Temporal Controller: cela tabela (11 M tačaka) | da | Radi sa istim podešavanjima kao pogled za jedan sat, direktno iz PostGIS-a. Svaki kadar je novi upit nad 11,2 M redova za tačke u tom vremenskom prozoru i obuhvatu mape (bez indeksa na `t`). Kada je vremenska navigacija isključena, QGIS iscrtava svih 11,2 M tačaka. |
| 3 MobilityDB `tgeompoint` direktno | ne | Sa uključenim *Also list tables with no geometry*, `mdb.trips` i `mdb.trips_simplified` se prikazuju kao *NoGeometry* (tip podatka *None*): QGIS ne prepoznaje kolonu `tgeompoint`, pa se vožnja može dodati samo kao tabela atributa. Pogledi (`trips_paths`, `positions_one_hour`) su zaobilazno rešenje. |
| 4 EDR dodatak: instalacija / veza | da, posle ispravke 1 | Instalira se iz repozitorijuma dodataka; server i kolekcije se učitavaju. Izbor EDR kolekcije nije uspevao (*argument 1 has unexpected type 'dict'*): pygeoapi šalje `observedProperty.label` kao jezički objekat, a dijalog očekuje string. Prikazuju se i Features kolekcije, ali ne nude upit. Parametri se prikazuju po nazivu, ne po ID-ju (`14` = *Precipitation*, `T2M` = *Air temperature 2 m above ground*). Output CRS je popunjen (CRS84), Output format ostaje prazan (pygeoapi ne navodi formate po upitu); upiti i dalje rade. Vremenski opseg je podrazumevano ceo obuhvat kolekcije. |
| 4 EDR dodatak: inca-grid position | da, posle ispravke 2 | Preuzimanje je radilo, učitavanje nije (*type object 'Type' has no attribute 'DateTime'*, greška dodatka pri prelasku na Qt 6). Učitava se kao sloj tačaka: jedna tačka po vremenskom koraku na istom mestu, sa kolonama `T2M` i `time`. U osnovnom QGIS-u nema grafikona vremenske serije; čita se preko tabele atributa. |
| 4 EDR dodatak: inca-grid cube | da | 46 × 35 ćelija (0,01°), 24 sata 12. novembra. Učitava se kao jedan GeoTIFF raster po satu u grupi, svaki sa svojim satom kao vremenskim opsegom, pa se animira u Temporal Controller-u bez dodatnog podešavanja (iscrtava se samo sloj za trenutno vreme mape). Podrazumevano siv jednokanalni stil. |
| 4 EDR dodatak: stations-edr locations | da, posle ispravke 3 | Nije uspevalo sa *Missing `referencing` element in coverage collection*: pygeoapi stavlja `referencing` u domain svakog coverage-a, a dodatak proverava samo kolekciju. Posle toga se učitava kao sloj tačaka, jedna tačka po 10-minutnom koraku. Lista lokacija prikazuje samo FROST ID-jeve, bez naziva stanica, a svaka stanica se pojavljuje 9 puta (jednom po Datastream-u, 153 stavke za 17 stanica). |
| 4 EDR dodatak: stations-edr area | da, posle ispravke 3 | Poligon nacrtan na mapi; po jedna tačka za svaku stanicu unutar njega, svaka sa svojom vremenskom serijom. |

Korišćena verzija QGIS-a: 4.2.3 (Belém do Pará), `edr_plugin` 1.1.0 · Datum: 2026-11-16 (ID-jevi u tabeli
su iz te instalacije)
