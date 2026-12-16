# Gathio

[Gathio](https://github.com/lowercasename/gathio) makes event pages with RSVPs and comments. It runs at `https://events.comet-stork.ts.net`, for tailnet members only.

It has no accounts and does not use tsidp. Each tailnet member can make an event. A person types their own name in an RSVP, and Gathio does not check it.

**Save the edit link when you make an event.** Gathio sends no email, so the link is the only way to change the event.

An event shows on the front page only if its maker selects the public list. Other events need their link. A calendar app can import an event, and can follow an event group.

## First deploy

1. In the TrueNAS UI, create these datasets or folders. Do not create them with `zfs create`.
   - `/mnt/Fast/Configuration/gathio/images`
   - `/mnt/Fast/Configuration/gathio/mongodb/data` and `/mnt/Fast/Configuration/gathio/mongodb/backups`
   - `/mnt/Fast/Configuration/tailscale/state-gathio`
2. Create the stack: `nu scripts/portainer-sync.nu create gathio`. It needs no values of its own.
3. Make sure that the `events` node has `tag:container` and `tag:tools` in the admin console. Without them, taildash does not show it.

## Find a lost edit link

On minerva, use this command. It prints the name, the ID and the edit token of each event:

```bash
docker exec gathio_db mongosh --quiet gathio --eval 'db.events.find().forEach(e => print(e.name, e.id, e.editToken))'
```

The edit link is `https://events.comet-stork.ts.net/<ID>?e=<edit token>`.

## Backups

`gathio_db_backup` makes a dump of MongoDB each day and keeps 14 days. The images of the events are in `/mnt/Fast/Configuration/gathio/images`, and the dump does not contain them.
