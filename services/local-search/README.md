# Local search

Taildash search providers of local, public data: things to do near home, not apps of this homelab. Each data source is its own provider, with its own container and tailnet node, so a source can be added, changed or removed alone. They read public sites on the internet, link no account, and hold no secret of a viewer. Every tailnet member can search them (`tag:local`), except Google Maps.

| Provider | Node | Searches |
|---|---|---|
| Alamo Drafthouse | `alamo-search` | The films and the next showings of the Bay Area cinemas (`market: sf`): `dune`, `!showtime date:saturday`, `new mission`. |
| Jack London Square | `jls-events-search` | The events board of jacklondonsquare.com: `!event date:saturday`, `santa`. |
| Oakland farmers markets | `markets-search` | The days and hours of the Jack London Square, Grand Lake and Old Oakland markets, from the config: `!market`, `market date:sunday`. Check them each season and add the closed days to `exceptions`. It also has yearly events on fixed dates under `dated`, such as KublaCon (`kublacon`, `!event date:2027-05-29`); check those dates each year. |
| Vox | `voxbody-search` | The classes and events of Voxbody Studio, from its Tockify iCal feed: `!event voxbody`, `yoga date:+1week`. |
| BART | `bart-search` | The next trains at a station, live, and the timetable of a day: `12th st`, `bart lake merritt`, `!train date:saturday`. Set `home_stops` to list your stations with no words. |
| Google Maps | `gmaps-search` | The places of saved lists of Google Maps: `!place`, `ramen at:oakland`. Only Sam and the partners can search it (`tag:places`), because the lists are private. Each share link is a secret file. |
| Weather | `weather-search` | The forecast of Oakland and San Francisco from the National Weather Service: today by the hour, the next days, and the alerts, with a picture of the sky: `weather`, `weather san francisco`, `!weather date:tomorrow`, `rain`. |
| Planes overhead | `planes-search` | The planes in the air within 15 nautical miles of Oakland, from adsb.lol, on a large radar tile whose back lists the nearest planes and links each to globe.adsb.lol: `planes`, `!flight`, `cessna`, `ual1180`. Without a key it reads adsb.lol at most every 3 minutes and 450 times a day. |
| SF Bay Ferry | `ferry-search` | The next ferries at a terminal, live, and the timetable of a day, from 511.org: `oakland ferry`, `ferry building`, `!ferry date:saturday`. Needs a 511.org token. |

None of them sends the words of a search to the internet: each reads its whole source on a timer and searches its own copy.

## First deploy

1. Merge the tailnet policy in homelab-private that adds `tag:local` (bookmark `samw/local-search`).
2. Make the state folder of each provider, owned by the image user:

   ```sh
   cd /mnt/Fast/Configuration
   sudo install -d -o 65532 -g 65532 -m 700 local-search/alamo local-search/jls-events local-search/markets local-search/voxbody local-search/bart local-search/ferry local-search/weather local-search/planes local-search/secrets
   ```

   Then put the Mall Maverick key of Jack London Square in `local-search/secrets/mallmaverick_key`, readable by `65532`. The key is public: it is `API_KEY` in the script `https://jacklondonsquare.com/_nuxt/28e4fe9.js` that every visitor's browser loads (the file name changes when the site changes). Keep it out of this repo anyway:

   ```sh
   read -rs 'KEY?Mall Maverick key: '; echo
   printf '%s' "$KEY" | sudo tee local-search/secrets/mallmaverick_key >/dev/null; unset KEY
   sudo chown 65532:65532 local-search/secrets/mallmaverick_key
   sudo chmod 400 local-search/secrets/mallmaverick_key
   ```

   Put the 511.org token of the ferry in `local-search/secrets/511_token` the same way. Ask for a free token at https://511.org/open-data/token. It allows 60 requests in an hour, so don't share it with other tools:

   ```sh
   read -rs 'TOKEN?511.org token: '; echo
   printf '%s' "$TOKEN" | sudo tee local-search/secrets/511_token >/dev/null; unset TOKEN
   sudo chown 65532:65532 local-search/secrets/511_token
   sudo chmod 400 local-search/secrets/511_token
   ```
3. Make an auth key with the tags `tag:provides-search` and `tag:local`. Make it reusable when you add several providers at once, and remove it after their first start. Set it as `TAILDASH_SEARCH_AUTHKEY` in the values file of `scripts/portainer-sync.nu`, under `local-search`.
4. Create the stack: `nu scripts/portainer-sync.nu create local-search`.

After the first start, the admin page of Taildash lists each provider under Search providers.

## Google Maps lists

`gmaps-search` reads saved lists of Google Maps. Anyone with the share link of a list can read it, so the links live in secret files on minerva, never in this repo. Only Sam and the partners can search it: its node has `tag:places`, granted to `group:places-users` and `group:partners` in homelab-private.

1. Merge the tailnet policy in homelab-private that adds `tag:places` (bookmark `samw/places-tag`).
2. Make the state folder and the folder of the links. The state keeps a copy of each list with its link, so both are private:

   ```sh
   cd /mnt/Fast/Configuration
   sudo install -d -o 65532 -g 65532 -m 700 local-search/gmaps local-search/secrets/gmaps
   ```

3. For each list in the config, put its share link in the file of its `url_file`: `vegan`, `gluten-free`, `food` and `tea`. In Google Maps, open the list, select **Share**, and copy the link. The loop asks for each link, and keeps it out of the history:

   ```sh
   for f in vegan gluten-free food tea; do
     read -rs "LINK?Share link of $f: "; echo
     printf '%s' "$LINK" | sudo tee local-search/secrets/gmaps/$f >/dev/null; unset LINK
     sudo chown 65532:65532 local-search/secrets/gmaps/$f; sudo chmod 400 local-search/secrets/gmaps/$f
   done
   ```

   To add a list, add `- name: <name>` and `url_file: /secrets/<file>` to `gmaps-search` in `docker-compose.yaml`, and its file here.
4. Make an auth key with the tags `tag:provides-search` and `tag:places`, not `tag:local`. Set it as `TAILDASH_SEARCH_PLACES_AUTHKEY` under `local-search` in the values file, with `nu scripts/portainer-sync.nu config edit local-search`.
5. Redeploy: `nu scripts/portainer-sync.nu redeploy local-search`. The log says `gmaps: list "Vegan" ...` only when a list fails, and never shows a link.

## Add a provider

Add a config and a service like `alamo-search`, with its own hostname, container name and state folder (`/mnt/Fast/Configuration/local-search/<name>`). Make the state folder before the deploy, and set an auth key for its first start.
