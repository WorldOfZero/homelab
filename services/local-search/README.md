# Local search

Taildash search providers of local, public data: things to do near home, not apps of this homelab. Each data source is its own provider, with its own container and tailnet node, so a source can be added, changed or removed alone. They read public sites on the internet, link no account, and hold no secret of a viewer. Every tailnet member can search them (`tag:local`).

| Provider | Node | Searches |
|---|---|---|
| Alamo Drafthouse | `alamo-search` | The films and the next showings of the Bay Area cinemas (`market: sf`): `dune`, `!showtime date:saturday`, `new mission`. |
| Jack London Square | `jls-events-search` | The events board of jacklondonsquare.com: `!event date:saturday`, `santa`. |
| Oakland farmers markets | `markets-search` | The days and hours of the Jack London Square, Grand Lake and Old Oakland markets, from the config: `!market`, `market date:sunday`. Check them each season and add the closed days to `exceptions`. It also has yearly events on fixed dates under `dated`, such as KublaCon (`kublacon`, `!event date:2027-05-29`); check those dates each year. |
| Vox | `voxbody-search` | The classes and events of Voxbody Studio, from its Tockify iCal feed: `!event voxbody`, `yoga date:+1week`. |
| BART | `bart-search` | The next trains at a station, live, and the timetable of a day: `12th st`, `bart lake merritt`, `!train date:saturday`. Set `home_stops` to list your stations with no words. |
| SF Bay Ferry | `ferry-search` | The next ferries at a terminal, live, and the timetable of a day, from 511.org: `oakland ferry`, `ferry building`, `!ferry date:saturday`. Needs a 511.org token. |

None of them sends the words of a search to the internet: each reads its whole source on a timer and searches its own copy.

## First deploy

1. Merge the tailnet policy in homelab-private that adds `tag:local` (bookmark `samw/local-search`).
2. Make the state folder of each provider, owned by the image user:

   ```sh
   cd /mnt/Fast/Configuration
   sudo install -d -o 65532 -g 65532 -m 700 local-search/alamo local-search/jls-events local-search/markets local-search/voxbody local-search/bart local-search/ferry local-search/secrets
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

## Add a provider

Add a config and a service like `alamo-search`, with its own hostname, container name and state folder (`/mnt/Fast/Configuration/local-search/<name>`). Make the state folder before the deploy, and set an auth key for its first start.
