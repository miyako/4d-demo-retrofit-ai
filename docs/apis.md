# External services

All three are public and need no key. `cs.Http` uses 4D's own `4D.HTTPRequest`, waits at most 20 seconds and logs every request in `ApiLog` (Settings ▸ External requests). A failure never changes stored data.

| Service | Used for | Trigger | Stored | Repeat |
|---|---|---|---|---|
| [OpenStreetMap Nominatim](https://nominatim.org/) | Address search for a new building | **Find address on the map** | Address, coordinates, source, time | Never automatic; at most one request a second, as its policy asks |
| [Open-Meteo archive](https://open-meteo.com/) | Three years of daily mean temperatures, turned into degree days (base 18 °C) | **Climate** | Monthly degree days, yearly mean, time | Cache 30 days |
| [ADEME, energy certificates of existing dwellings](https://data.ademe.fr/) | Bands of homes in the same postcode | **Nearby** | Count per band, source, time | Cache 30 days |

Hold ⌥ while pressing **Climate** or **Nearby** to ignore the cache. New climate data does not alter an issued assessment; issue a new one to use it.

Only the typed address, a building's coordinates or its postcode are sent, with a general program name as user agent. Answers are checked (type, range, completeness) before anything is stored. `Resources/fixtures` holds recorded real answers for the automated tests; the in-application run calls the live services.

**Licences.** Weather data by Open-Meteo.com, CC BY 4.0. © OpenStreetMap contributors, ODbL. ADEME data under Licence Ouverte / Etalab 2.0.
