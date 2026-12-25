# qbx_idcard

Physical ID cards for Qbox. The card is a real prop in the player's hand. Its front and back show the character's photo, name, date of birth and card number, so everyone nearby sees it in the world. Nothing pops up on anyone's screen.

- **Show (E):** hold the card up. The player you face gets a close-up of it.
- **Hand over (J):** the other player has to accept (rebind it under Settings > Key Bindings > FiveM). The card then moves into their hand and they can look at it, flip it and hand it back. If they walk away or disconnect, it returns to the owner.
- **Look (F):** close-up camera. Move the mouse to tilt the card and catch the hologram, press Space to flip it to the back.
- The photo is taken with the character's first card and reused for new ones. Each card keeps the photo it was issued with.
- The design is a modern state ID: a dark front with security-print lines, a hologram and a machine-readable zone, and a light back with a barcode and the state seal. Each card type has its own accent colour. The badge shows `issuer.emblem` from `configs/server.lua` (the Qbox duck by default), and the seal follows `issuer.state`.

## Requirements

- ox_lib 3.27.0 or newer
- oxmysql
- qbx_core
- ox_inventory

The three tables in `sql/schema.sql` are created on first start. Import that file yourself if your database user may not create tables; without them no card can be issued. `qbx_idcard_photo_store` stores each unique WebP, JPEG or PNG photo once as binary bytes, deduplicated by SHA-256. `qbx_idcard_cards` holds immutable card-to-photo references and `qbx_idcard_profiles` holds each character's current photo. New cards carry only the photo's ID in their inventory metadata; cards from the old version keep their `mugShot` there too.

New cards reuse the character's current photo. Admins can retake it with `/idcardphoto [id]` or the server export `updatePhoto(source)`; existing cards keep their original photo. `photos.retakeOnIssue` opts into a retake for each newly issued card. Viewers download photos separately through an authorized, rate-limited callback, with bounded client and server caches.

Unused photos are removed after the configured grace period (60 minutes): when the resource starts, every 24 hours and with `/idcardcleanup`. Neither cards nor character profiles may reference a photo being removed. Configure this and the storage provider in `configs/server.lua`; no external image host is required.

Upgrading the earlier in-hand version: keep `qbx_idcard_photos`. Its rows are imported lazily when the corresponding card is used. Images over 60 KB or 256 pixels are re-encoded first, only by the client of the character named on the card; until then the card shows the original. Failed conversions retain the old row for retry. The old table is never dropped automatically; only the rows of a deleted character are removed. Original inventory `mugShot` photos are imported on first use too.

## Items

Add to `ox_inventory/data/items.lua`:

```lua
['id_card'] = {
    label = 'Identification Card',
    weight = 10,
    stack = false,
    close = true,
    client = { image = 'nui://qbx_idcard/web/images/id_card.png' },
},

['driver_license'] = {
    label = 'Drivers License',
    weight = 10,
    stack = false,
    close = true,
    client = { image = 'nui://qbx_idcard/web/images/driver_license.png' },
},

['weaponlicense'] = {
    label = 'Weapon License',
    weight = 10,
    stack = false,
    close = true,
    client = { image = 'nui://qbx_idcard/web/images/weaponlicense.png' },
},

['lawyerpass'] = {
    label = 'Lawyer Pass',
    weight = 10,
    stack = false,
    close = true,
    client = { image = 'nui://qbx_idcard/web/images/lawyerpass.png' },
},
```

## Issuing cards

- A blank card (from `/giveitem`, a shop or `starterItems`) is filled in with the character's details and photo the first time it is used.
- `/issueid [id] [card]` (admin) issues a filled card to a player.
- Server export: `exports.qbx_idcard:issueCard(source, 'driver_license')` returns `true` when the card was given.

## Languages

Prompts, notifications, the key binding and the `/issueid` help use ox_lib locales in `locales/`: ar, cs, da, de, en, es, et, fi, fr, it, nl, pl, pt, pt-br, ro, sk, sv, tr. Set the language with `setr ox:locale "de"` in your server.cfg. Card text (titles, agency, legal lines) is set per card in `configs/server.lua`.

## Upgrading from the old qbx_idcard

Drop-in replacement for the default setup. If you changed the old `config/shared.lua`, see the last point.

- Same item names: `id_card`, `driver_license`, `weaponlicense`, `lawyerpass`.
- `exports.qbx_idcard:GetMetaLicense(source, items)` and `exports.qbx_idcard:CreateMetaLicense(source, items)` still work, so `qbx_core` starter items and `qbx_cityhall` keep giving cards. `CreateMetaLicense` now returns whether all cards were given.
- Card metadata keeps the old fields (`cardtype`, `citizenid`, `firstname`, `lastname`, `birthdate`, `sex`, `nationality`, `badge`), and the inventory tooltip shows the same details.
- Cards players already own keep working. The first time one is used, it gets a card number, and its saved `mugShot` becomes the card photo (a new photo is taken if it has none or an unusable one, such as a web address).
- The server event `um-idcard:server:sendData` still shows a card, but only if the player carries that item. The popup is gone, and with it the `um-idcard:client:*` events.
- `MugShotBase64` is no longer needed.
- Job badges from the old config are not drawn on the new cards.
- The old `config/shared.lua` is no longer read. Card types you added to its `licenses` go into `cards` in `configs/server.lua`. Until then those items do nothing when used, and the server console warns when a resource asks for one.

Card types, text, validity and server distance checks are in `configs/server.lua`. Hand offsets and client distances are in `configs/client.lua`, and the show time is in `configs/shared.lua`.

## Credits

- [Geist](https://vercel.com/font) and [Commit Mono](https://commitmono.com) fonts, SIL Open Font License.
- Duck logo by the [Qbox Project](https://github.com/Qbox-project).
- Replaces the fork of [um-idcard](https://github.com/alp1x/um-idcard) by uyuyorum that this resource used to be.

## License

[GNU General Public License v3.0](LICENSE)
