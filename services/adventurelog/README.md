# AdventureLog

[AdventureLog](https://github.com/seanmorley15/AdventureLog) keeps trips, places and a map of the world. It runs at `https://trips.comet-stork.ts.net`. The trips of a person are private until that person shares them.

It gets data from two other stacks, so nobody types it twice:

- **AirTrail**: the `airtrail-sync` container copies flights into AdventureLog.
- **Immich**: a person can add photos from Immich to a place.

## First deploy

1. In the TrueNAS UI, create these datasets or folders. Do not create them with `zfs create`.
   - `/mnt/Fast/Configuration/adventurelog/media`
   - `/mnt/Fast/Configuration/adventurelog/postgresql/data` and `/mnt/Fast/Configuration/adventurelog/postgresql/backups`
   - `/mnt/Fast/Configuration/tailscale/state-adventurelog`
2. In the tsidp UI (`https://idp.comet-stork.ts.net`), create a client with the redirect URI `https://trips.comet-stork.ts.net/accounts/oidc/tsidp/login/callback/`. The `/` at the end is necessary.
3. Set the values: `nu scripts/portainer-sync.nu config edit adventurelog`.
   - `ADVENTURELOG_SECRET_KEY`, `ADVENTURELOG_DB_PASSWORD` and `ADVENTURELOG_ADMIN_PASSWORD`, each from its own `openssl rand -hex 32`.
4. Create the stack: `nu scripts/portainer-sync.nu create adventurelog`. The first start downloads the countries of the world, which can take several minutes and needs about 2 GB of memory.
5. Make sure that the `trips` node has `tag:container` and `tag:flights` in the admin console. It uses the tag of AirTrail, so the same people see both tiles.
6. Open `https://trips.comet-stork.ts.net/admin/` and log in as `admin`. Under **Social applications**, add one:
   - Provider: OpenID Connect. Provider ID: `tsidp`. Name: `Tailscale`.
   - Client ID and secret key: from the tsidp client.
   - Settings: `{"server_url": "https://idp.comet-stork.ts.net"}`
   - Sites: move the only site to the chosen list.
7. Log out, and log in with Tailscale. The first login of each person makes an account.

## Copy flights from AirTrail

Each person decides if their flights are copied.

1. In AirTrail, under **Settings > Security**, the person makes an API key. Read access to their own flights is sufficient.
2. In AdventureLog, under **Settings > Security**, the person makes an API key.
3. Add `<AirTrail key>|<AdventureLog key>` to `ADVENTURELOG_SYNC_KEYS`, with a space between people. Then deploy the stack again.

**An AdventureLog key gives full access to the account of that person**, and an admin of Portainer can read it.

The sync runs each 15 minutes:

- It copies the flights on which the person is a passenger. AirTrail is the source, so change a flight there. The sync replaces a change to the time, airports or flight number in AdventureLog.
- It puts a flight in the shortest trip with that date. People who share the trip then see the flight. If you move the flight to a different trip, it stays there.
- It does not copy notes, seats or other passengers.
- It ignores a flight for which AirTrail has only a month or a year.
- When a flight is gone from AirTrail, the sync deletes the copy. It keeps a copy that has a description, photo, file, rating or price.
- It finds its flights by their link. Do not change the link, or the sync makes a second copy.

`docker logs adventurelog-airtrail-sync` shows the result for each person.

## Photos from Immich

Each person connects their own Immich account in the settings of AdventureLog. The URL is `https://immich.comet-stork.ts.net/api`. The API key needs these permissions: `asset.read`, `asset.view`, `album.read`, `library.read` and `user.read`.

## Log in when tsidp is down

Log in as `admin` with `ADVENTURELOG_ADMIN_PASSWORD`.

## Backups

`adventurelog_db_backup` makes a dump of the database each day. Photos and files are in `/mnt/Fast/Configuration/adventurelog/media`, and the dump does not contain them.
