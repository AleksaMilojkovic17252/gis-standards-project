# Savremeni OGC API standardi

Projekat ispituje tri novija OGC standarda na jednom primeru: vozovi koji se kreću
kroz Austriju i meteorološke stanice duž pruga. Sve se pokreće lokalno, u Docker-u.

- **OGC SensorThings API** (FROST-Server): meteorološke stanice i merenja, uživo preko MQTT-a
- **OGC API – EDR** (pygeoapi): podaci sa stanica i INCA mreža (padavine, temperatura)
- **OGC API – Moving Features** (FastAPI nad MobilityDB): putanje vozova

Pored toga, upoređuje se čuvanje putanja u **MobilityDB** i u običnom **PostGIS**-u
(tačke i LineStringM) kroz benchmark od sedam upita (Q1–Q7). Rad se nalazi u folderu `paper/`
([PDF](<paper/Studijsko Istraživački Rad - Aleksa Milojković - 2100.pdf>)), a grafikoni u
`paper/figures/sr/`.

- [Brzo pokretanje](#brzo-pokretanje-ubuntu): od praznog računara do pokrenute aplikacije
- [`docs/demo-guide.md`](docs/demo-guide.md): obilazak projekta u pregledaču
- [`docs/api-examples.md`](docs/api-examples.md): primeri zahteva za sve API-je
- [`docs/qgis-guide.md`](docs/qgis-guide.md): isti podaci u QGIS-u (opciono)

## Potrebno

- Linux sa Docker Engine-om i Docker Compose v2 ili novijim (testirano sa Docker 29, Compose 5)
- x86-64 procesor
- preporučeno 32 GB RAM-a; može i sa manje uz izmenu dve vrednosti, vidi [Manje od 32 GB RAM-a](#manje-od-32-gb-ram-a)
- oko 15 GB slobodnog prostora na disku (Docker image-i, podaci, baze)
- internet veza: prvo pokretanje preuzima Docker image-e i pakete, jedan korak učitavanja pita
  GeoSphere API koje stanice imaju podatke, a podloga mape dolazi sa OpenStreetMap-a
- slobodni portovi **8090** i **25432** (oba se mogu promeniti u `.env`)

Ništa drugo ne treba instalirati. Python na računaru je potreban samo ako se sirovi podaci preuzimaju
ručno, umesto korišćenja priložene kopije.

## Brzo pokretanje (Ubuntu)

### 1. Instalacija Docker-a

```sh
sudo apt update
sudo apt install docker.io docker-compose-v2 docker-buildx
sudo usermod -aG docker $USER
```

**Odjaviti se i ponovo prijaviti**, pa proveriti da obe komande rade bez `sudo`:

```sh
docker ps
docker compose version
```

Ako je Docker već instaliran (npr. iz [Docker-ovog repozitorijuma](https://docs.docker.com/engine/install/ubuntu/)),
ovaj korak se preskače. Sve skripte projekta pokretati **bez `sudo`**.

### 2. Sirovi podaci

Preuzeti projekat, a zatim preuzeti sirove podatke i staviti ih u `data/raw/`:

**[Sirovi podaci na Google Drive-u](https://drive.google.com/file/d/1_312GHDUnymsDlHtmfgxuKem8HKsF88z/view)**

(Bez priložene kopije podaci se mogu preuzeti Python skriptama iz `data/`, vidi
[Samostalno preuzimanje podataka](#samostalno-preuzimanje-podataka).)

Rezultat mora da izgleda ovako:

```
data/raw/
├── geosphere/
│   ├── klima-v2-10min.metadata.json
│   └── klima-v2-10min/            34 fajla, <ID stanice>_<datum>.geojson
├── inca/                          20 fajlova, inca_<datum>.nc
└── osm/
    └── austria-261114.osm.pbf     oko 780 MB
```

Google Drive veliko preuzimanje može da podeli u više zip fajlova; sve ih raspakovati na isto mesto.
Provera iz foldera projekta:

```sh
ls data/raw/geosphere/klima-v2-10min.metadata.json data/raw/osm/austria-261114.osm.pbf
ls data/raw/geosphere/klima-v2-10min | wc -l    # 34
ls data/raw/inca | wc -l                        # 20
```

### 3. Pokretanje servisa

```sh
scripts/stack.sh up
```

Prvo pokretanje preuzima nekoliko GB Docker image-a, pa može da potraje. Završava se porukom
`Stack is up:` i spiskom adresa. Skripta pravi i `.env` (podešavanja) od `.env.example`; podrazumevane
vrednosti rade bez izmena.

Ako skripta javi `Permission denied` (moguće posle kopiranja preko zip-a ili Google Drive-a), pokrenuti
je sa `bash`, npr. `bash scripts/stack.sh up`.

### 4. Učitavanje podataka

```sh
scripts/data.sh all
```

Pokreće sve korake učitavanja redom i na brzom računaru traje oko 5 minuta (prvi put duže, jer se
preuzimaju i grade alati za učitavanje). Gotovo je kada poslednje linije kažu
`Wrote obs.stations, obs.observations, obs.series to ...`.

Dok podaci nisu učitani, web aplikacija prikazuje greške, a neki API zahtevi vraćaju HTTP 500. To je
očekivano.

### 5. Otvaranje aplikacije

**http://localhost:8090/**

Levo, pod *Servisi*, za sva tri servisa treba da piše *radi*. Na mapi su četiri pruge, obojene
meteorološke stanice i plavi vozovi. Dugme ▶ na dnu pokreće vozove.
[`docs/demo-guide.md`](docs/demo-guide.md) objašnjava svaki deo aplikacije.

## Adrese

Sve je dostupno na jednoj adresi, `http://localhost:8090` (`PUBLIC_PORT` u `.env`):

| Putanja | Servis |
|---|---|
| [`/`](http://localhost:8090/) | web aplikacija (React + Leaflet) |
| [`/sta/FROST-Server/v1.1`](http://localhost:8090/sta/FROST-Server/v1.1) | OGC SensorThings API 1.1 (FROST-Server) |
| `/sta/mqtt` | MQTT preko websocket-a (FROST-Server) |
| [`/ogc/`](http://localhost:8090/ogc/) | OGC API – Features i EDR (pygeoapi) |
| [`/mf/`](http://localhost:8090/mf/) | OGC API – Moving Features (Swagger UI na [`/mf/docs`](http://localhost:8090/mf/docs)) |

Baza (MobilityDB / PostGIS) je dostupna i na `localhost:25432` (`MOBILITYDB_HOST_PORT`) za `psql` i
QGIS: baza `trains`, korisnik i lozinka iz `.env` (podrazumevano `gis` / `changeme`).

## Zaustavljanje i ponovno pokretanje

```sh
scripts/stack.sh down       # zaustavlja servise, učitani podaci ostaju
scripts/stack.sh up         # ponovno pokretanje; podatke ne treba ponovo učitavati
scripts/stack.sh status     # servisi i njihovo stanje
```

Brisanje svega učitanog i počinjanje od praznog sistema:

```sh
docker compose down -v      # briše baze
scripts/stack.sh up
scripts/data.sh all
```

## Skripte

Svaka skripta postoji u dve verzije sa istim komandama: `.sh` za bash (Ubuntu i većina Linux sistema) i
`.fish` za fish shell. Koristi se bilo koja; u ostatku dokumentacije `scripts/data.sh rail` i
`scripts/data.fish rail` znače isto. Poruke koje skripte ispisuju su na engleskom.

| Skripta | Komande | Namena |
|---|---|---|
| `scripts/stack.sh`, `scripts/stack.fish` | `up`, `down`, `status` | gradnja, pokretanje i zaustavljanje servisa |
| `scripts/data.sh`, `scripts/data.fish` | `osm`, `rail`, `stations`, `inca`, `sta`, `trains1x`, `trains10x`, `obs`, `variants`, `all` | učitavanje podataka |
| `scripts/benchmark.sh`, `scripts/benchmark.fish` | `complexity`, `warm1x`, `warm10x`, `cold10x`, `sensitivity`, `charts`, `all` | benchmark |

### Koraci učitavanja

`scripts/data.sh all` izvršava prvih osam koraka ovim redom. Svaki se može pokrenuti i zasebno, ako su
prethodni već urađeni.

| Komanda | Šta radi | Trajanje |
|---|---|---|
| `osm` | pruge i železničke stanice iz OSM-a u šemu `rail` | 20 s |
| `rail` | pravi 4 linije, njihova stajališta i deonice sa brzinama | 5 s |
| `stations` | bira 17 meteoroloških stanica u `data/processed/selected_weather_stations.json` (treba internet) | 15 s |
| `inca` | priprema INCA mrežu u `data/processed/inca_crs84.nc` i restartuje pygeoapi | 15 s |
| `sta` | učitava stanice, merenja i model zemljišta u FROST | 100 s |
| `trains1x` | simulira 12. novembar (128 vožnji, 1,1 M tačaka) u bazu `trains_1x` | 30 s |
| `trains10x` | simulira 4–13. novembar (1.280 vožnji, 11 M tačaka) u bazu `trains` | 2 min |
| `obs` | kopira merenja iz FROST-a u šemu `obs` obe baze | 5 s |
| `variants` | pravi pet dodatnih baza za analizu osetljivosti (nije deo `all`) | 1 min |

Korak `sta` prvo briše sve iz FROST-a, pa se može bezbedno ponoviti. Pritom stanice dobijaju nove
numeričke ID-jeve: posle prvog učitavanja to su `Things(1)` do `Things(17)`, kao u dokumentaciji. Da bi
se ti ID-jevi vratili, treba [početi od praznog sistema](#zaustavljanje-i-ponovno-pokretanje).

### Bez skripti

```sh
cp .env.example .env
mkdir -p data/processed       # pre prvog pokretanja, inače ga Docker pravi kao root
docker compose up -d --build --wait
docker compose ps             # svi servisi treba da budu "healthy"
```

`docker compose` komande za svaki korak učitavanja nalaze se u `scripts/data.sh`. Koraci `stations` i
`inca` pišu u `./data` i izvršavaju se kao trenutni korisnik (`--user "$(id -u):$(id -g)"`), da fajlovi
ne bi pripadali root-u.

## Podaci

Period posmatranja je od 4. do 13. novembra 2026 (UTC): suv početak, pa dva kišna događaja (9–10.
novembra na zapadu, 12–13. novembra u celoj zemlji).

Vozovi su u dve baze: `trains` (10×, 10 dana; koriste je API-ji i web aplikacija) i `trains_1x`
(1×, 12. novembar, uz varijantu bez šuma). Obe imaju iste šeme (`mdb`, `postgis_points`, `postgis_lsm`,
`rail`, `obs`, `sim`). Svi podaci o vozovima su simulirani sa fiksnim seed-om, pa se ponovnim
učitavanjem dobijaju iste vožnje i isti ID-jevi vožnji.

### Samostalno preuzimanje podataka

Potrebno samo bez priložene kopije. Treba Python 3.10 ili noviji (bez dodatnih paketa).

```sh
python3 data/fetch_meta.py       # metapodaci GeoSphere Austria -> data/raw/geosphere/
python3 data/fetch_inca.py       # INCA mreža, 20 NetCDF fajlova -> data/raw/inca/
python3 data/fetch_stations.py   # 10-minutni podaci za 17 stanica
mkdir -p data/raw/osm            # za OpenStreetMap fajl ispod
```

OpenStreetMap izvod za Austriju treba ručno preuzeti sa
[Geofabrik-a](https://download.geofabrik.de/europe/austria.html) i sačuvati u `data/raw/osm/`.
Korišćen je `austria-261114.osm.pbf` (2026-11-14). Za drugi fajl postaviti `OSM_FILE` u `.env`; pruge i
rastojanja tada mogu malo da se razlikuju od vrednosti u dokumentaciji.

17 ID-jeva stanica u `data/fetch_stations.py` je rezultat koraka `stations`. Ako taj korak ikada izabere
druge stanice, treba ažurirati spisak i ponovo pokrenuti `fetch_stations.py`.

## Režim uživo (MQTT)

U aplikaciji uključiti *Uživo* kod meteoroloških stanica, pa pustiti jedan dan merenja u FROST i posle
toga obrisati ta merenja:

```sh
docker compose run --rm -e STEPS=24 sta-loader python replay_observations_live.py   # 2 h 12. novembra kao 14. novembar, ~2 min
docker compose run --rm sta-loader python delete_replayed_observations.py           # briše sve posle 13. novembra 23:50
```

Brisanje uraditi pre benchmarka i pre koraka `obs`. Detalji: [`docs/api-examples.md`](docs/api-examples.md) §1.11.

## Benchmark (MobilityDB i PostGIS)

Opciono, nije potrebno za rad aplikacije. Upiti su u `benchmark/sql/<model>/`. Podaci moraju biti
učitani, a za vreme merenja ništa drugo ne sme da koristi bazu.

```sh
scripts/benchmark.sh complexity    # broj linija i tokena SQL-a po upitu
scripts/benchmark.sh warm1x        # svi indeksi na trains_1x (~20 min, uključujući 3 prekoračenja vremena)
scripts/benchmark.sh warm10x       # svi indeksi na trains (~60 min, uključujući 3 prekoračenja vremena)
scripts/data.sh variants           # pet varijanti podataka za analizu osetljivosti (~1 min)
scripts/benchmark.sh sensitivity   # najbolji indeksi na pet varijanti (~7 min)
python3 benchmark/analyze_sensitivity.py   # provera unapred zadatog kriterijuma
scripts/benchmark.sh charts        # grafikoni u paper/figures/
```

Rezultati su u `benchmark/results/<oznaka>/`: `summary.csv` (medijana, minimum, maksimum, broj redova,
kontrolna vrednost odgovora), `runs.csv`, `indexes.csv` (veličina i vreme pravljenja indeksa) i
`environment.json`.

Folder već sadrži rezultate korišćene u radu. Novo merenje **dopisuje** redove u iste CSV fajlove
(grafikoni tada koriste najnovije vrednosti), a `charts` **prepisuje** grafikone. Ako treba sačuvati
originale, prvo kopirati `benchmark/results/` i `paper/figures/`. Vremena izvršavanja zavise od računara.

Merenja sa hladnim kešom (`scripts/benchmark.sh cold10x`) postoje, ali nisu korišćena: restart
kontejnera ne prazni keš fajlova na računaru domaćinu.

## Manje od 32 GB RAM-a

Podešavanja baze su namenjena računaru sa 32 GB. Na manjem računaru smanjiti ove dve vrednosti u `.env`
pre prvog `up` (ako su servisi već pokrenuti, ponovo pokrenuti `scripts/stack.sh up`):

| RAM | `MOBILITYDB_SHARED_BUFFERS` | `MOBILITYDB_EFFECTIVE_CACHE_SIZE` |
|---|---|---|
| 32 GB (podrazumevano) | `8GB` | `20GB` |
| 16 GB | `4GB` | `10GB` |
| 8 GB | `2GB` | `4GB` |

Menja se samo brzina; vremena iz benchmarka tada nisu uporediva sa onima iz rada.

## Rešavanje problema

| Problem | Rešenje |
|---|---|
| `permission denied while trying to connect to the Docker daemon` | `sudo usermod -aG docker $USER`, pa se odjaviti i ponovo prijaviti. Ne koristiti `sudo` za skripte. |
| `port is already allocated` | Promeniti `PUBLIC_PORT` ili `MOBILITYDB_HOST_PORT` u `.env` i ponovo pokrenuti `up`. U linkovima iz dokumentacije koristiti novi port. |
| Neki servis nije "healthy" posle `up` | `docker compose logs <servis>` pokazuje razlog. Na sporoj vezi ponovo pokrenuti `scripts/stack.sh up`. |
| `PermissionError ... /data/processed/...` | Folder je Docker napravio kao root: `sudo chown -R $USER: data/processed`, pa ponoviti korak. |
| Korak `osm`: fajl nije pronađen | Proveriti `data/raw/osm/` i `OSM_FILE` u `.env`. Ako je Docker napravio folder kao root: `sudo chown -R $USER: data/raw`. |
| Korak `stations` javlja mrežnu grešku | GeoSphere API nije bio dostupan. Pokušati kasnije. |
| Korak `inca`: `must supply at least one object to concatenate` | `data/raw/inca/` je prazan ili na pogrešnom mestu. |
| Prijava na bazu ne radi posle promene lozinke u `.env` | Lozinke se postavljaju pri prvom pravljenju baze: [početi od praznog sistema](#zaustavljanje-i-ponovno-pokretanje). Koristiti samo slova i cifre. |

`MOBILITYDB_DB=trains` ne menjati; skripte za benchmark očekuju to ime.

## QGIS

Provera da li QGIS može da čita iste podatke opisana je u [`docs/qgis-guide.md`](docs/qgis-guide.md),
a potrebne ispravke EDR dodatka u [`docs/qgis-edr-plugin-fixes.md`](docs/qgis-edr-plugin-fixes.md).
Gotov QGIS projekat je `testing_standards.qgz`.

## Struktura projekta

| Folder | Sadržaj |
|---|---|
| `data/` | skripte za preuzimanje i pripremu; sirovi i obrađeni podaci (nisu u git-u) |
| `sta-loader/` | učitavanje stanica i merenja u FROST; model zemljišta; MQTT ponavljanje |
| `train-simulator/` | pruge, izbor stanica, simulacija i učitavanje vozova |
| `services/` | podešavanja za nginx, pygeoapi, MobilityDB i Moving Features API |
| `web/` | web aplikacija |
| `benchmark/` | upiti, skripta za merenje i rezultati |
| `scripts/` | pomoćne skripte (bash i fish) |
| `docs/` | uputstva, primeri zahteva, [verzije komponenti](docs/versions.md) |
| `paper/` | rad, prezentacija i grafikoni |

## Izvori podataka

- Meteorološki podaci: [GeoSphere Austria Data Hub](https://data.hub.geosphere.at), CC BY 4.0
- Pruge: © OpenStreetMap contributors, ODbL, preko [Geofabrik-a](https://download.geofabrik.de)
- Vlažnost zemljišta, vozovi i red vožnje su **simulirani**
