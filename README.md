# Sku - WoW Screen Reader Addon (TBC 2.5.5) - Source

Full source of the **Sku** addon for World of Warcraft Burning Crusade Classic (interface 2.5.5), version **41.06**. Sku makes WoW playable for blind and visually impaired players.

This repository holds the **complete addon** so that others can fork, branch, build and run it. It is the source counterpart to the ready-to-play download (zip) on the Releases page.

## What is in this repository

This is the complete `Sku` addon folder: all Lua, XML and TOC code, data tables (creatures, items, spells, quests, routes, wiki), locales, fonts, UI assets and the full voice audio (text-to-speech mp3/ogg). Nothing is stripped out; the repository is self-contained and playable.

Note: the separate companion sound packs (`SkuAudioData_fast_de`, `SkuBeaconSoundsets`, `SkuCustomBeaconsAdditional`, `SkuCustomBeaconsEssential`) are their own addons and are distributed via the release zip, not in this repository.

## Trying it out

Clone or fork this repository and copy the `Sku` folder into your `Interface\AddOns` directory. The addon runs fully, including voice output.

For a packaged, ready-to-play build (including the companion sound packs), download the latest `Sku-41.06.zip` from the Releases page and extract it into `Interface\AddOns`.

## Contributing (fork and branch)

1. Fork this repository to your own GitHub account.
2. Create a branch for your change: `git checkout -b my-change`.
3. Commit and push to your fork, then open a pull request.

## Structure (overview)

- `Sku/Sku.toc` - table of contents, load order
- `Sku/Core.lua`, `Sku/embeds.xml` - entry points
- `Sku/SkuCore`, `Sku/SkuNav`, `Sku/SkuMob`, `Sku/SkuAuras`, `Sku/SkuChat`, `Sku/SkuQuest`, `Sku/SkuAdventureGuide`, `Sku/SkuDispatcher`, `Sku/SkuZOptions` - modules
- `Sku/SkuDB` - data tables (creatures, items, spells, quests, routes, wiki)
- `Sku/SkuAudioData`, `Sku/audio` - voice audio
- `Sku/Libs` - third-party libraries
- `Sku/locales` - translations

## License

See `Sku/LICENSE.txt`.

---

## Deutsch (Kurzfassung)

Vollständiger Quellcode des Sku-Addons für World of Warcraft Burning Crusade Classic (2.5.5), Version 41.06. Sku macht WoW für blinde und sehbehinderte Spieler spielbar.

Dieses Repository enthält das komplette Addon zum Forken, Branchen, Bauen und Spielen: gesamter Code, alle Datentabellen, Lokalisierungen, Schriften, UI-Grafiken und die vollständige Sprachausgabe. Es ist selbständig lauffähig.

Die separaten Soundpakete (SkuAudioData_fast_de, SkuBeaconSoundsets, die Custom-Beacons) sind eigene Addons und liegen im Release-Zip, nicht in diesem Repository.

Zum Mitarbeiten: Repository forken, einen Branch anlegen, Änderungen committen und einen Pull Request öffnen.
