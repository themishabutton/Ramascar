# Ramascar • private test • 19 December 2026

Ramascar is a working title. This is an independent modification of the supplied October project. Download just the place to play. The archive is for source, notices, editable images and tests.

## Build 02

19 December 2026. The title screen includes a RANKS button for the global top ten and your points. The first release uses a cumulative win score, not Elo or a separate matchmaking queue. A public match needs spawned humans on opposing sides. Each winning human who has not left earns 30 points. A team win credits eligible members. Solo, Studio, spectators, abandoned games, bot-only opposition and paid private servers do not count. The game server decides results. Scores are keyed by Roblox UserId in RamascarWins_v1. The sorted view RamascarTop_v1 reads the ten highest scores around every 90 seconds in hubs. Records track 64 recent result IDs for retry deduplication. Writes can fail after three attempts. Rejoining can repair a stale sorted entry from a saved record. Test live persistence, teleport results and datastore throttling before release. This system does not prevent colluding accounts from farming wins.

The attack slider is unchanged. Onboarding no longer holds back a hidden fraction of capacity. The label layer shrinks a stale label immediately when land drops by at least 22% or the anchor falls. A tiny enemy with four or fewer tiles loses its text unless hovered. This does not change ownership or confer a kill.

The place uses local UI images, six computed map previews, six rail masks, fourteen menu masks, Roblox system fonts, avatar thumbnails and built-in effects. External music and some decorative shadows and gradients are omitted. Train and shell markers use simplified symbols. Test rendering, especially on low-memory phones. See RELEASE.md for permissions and launch status.

To regenerate the extra textures from a built place, create the .art directory, run lune run generate and python3 pack-extra.py, then rebuild. These steps are optional. Generated modules are committed. Run python3 refresh.py after intentional edits to update manifest hashes.

## Changes

- Everyone starts with Reinforcements unlocked. Each successful call costs 100,000 more match gold, starting at 100,000 and capped at 1,000,000. The tenth and subsequent calls cost 1,000,000 each. Each commander starts fresh per match. The original 30-second cooldown and up to 20% of capacity remain. Calling near capacity buys only the room left at full price.
- Build tray retains seven base items, three original nuclear options and Reinforcements. All other Arsenal bits are rejected by the simulation. Removed 17 modules for commercial windows, paid takeover, prices, rewards and subscriptions. Removed server receipt handlers, purchase grants and star trackers. Inactive shared catalog entries, event numbers and some hidden result widgets remain for compatibility.
- LOOKS includes 23 territory skins and 288 flags. Choose None to reset. Standard country flags also set the ball even when a nation uses that country. The 30 special badges use the flag slot and leave the default ball. Selection uses the server wardrobe and attempts to save in Wardrobe_v1 by UserId in live servers. Studio keeps selections only in memory. Live save and reload are unverified.
- Parties of up to four are enabled. Normal public lobbies use Roblox MemoryStore where available. A published test is needed for reserved-server travel. The original world lobby supports up to 50 players subject to server capacity. See the victory ladder below. No feedback inbox is included.
- Deferred ideas stay outside the release. Explore four times the players with half-width and half-height starting countries, half capture speed and normal gold income. Explore Storm as an area attack.

## Private test checklist

1. Open the place, press F5, select LOOKS, equip a skin and a country, then launch World solo. Check the chat toggle, countryball, first price, second price after cooldown, final conquest and elimination notice. Stop with Shift+F5.
2. Save as a new private game via Studio File > Publish on your own account. Keep external HTTP and Studio API access off. Enable Mesh / Image APIs for the published game in Creator Dashboard under Configure > Settings if your account qualifies. Check the map and embedded images in the Roblox app.
3. Rejoin after changing cosmetics to verify saving. Test invites, party travel, a full public match and return to lobby with authorized testers before release. No third party lobby secret is needed. Use the official publishing checklist at https://create.roblox.com/docs/production/publishing/publish-experiences-and-places
4. Before public release, resolve the licensing and asset questions under Credits below and provide players with the actual modified source. The in-game GitHub reference identifies the original repository only.

## Studio setup

Use **Ramascar-02.rbxlx** in Roblox Studio. A source rebuild is optional. Save your other work, use one Studio window, and leave third-party HTTP access and Studio API access off. Use F5, select PLAY SOLO, choose World and START, then select a free starting position. Shift+F5 stops the test. Look for the [October] markers in Studio Output. The original code can warn that DataStores are unavailable for an unpublished place. Keep access private during testing.

Ports and factories now use independent price progressions (125k, 250k, 500k, then 1M). Upgrades affect only their own type. Applies to players and AI. Changes dated 18 December 2026.

## Local artwork, 19 December 2026

The 52 IDs flagged in the Studio log are replaced. Seven additional controls and two additional countryball sheets use matching art. All 61 original IDs are kept in design/index.json for reference. No original image files were present in the provided archive. The new art uses full-colour shapes, seven expressions, 258 flag entries, a nine-building strip, 30 themed card illustrations, map effect frames and preview backgrounds. Symbols on flags and badges use the installed Noto Color Emoji font by Google and contributors. See design/Noto-emoji-notices.txt. Small details and special flags are stylized. The second build also removes the other numeric Roblox asset URLs.

Each local image is decoded once per client on first use with the map decoder and drawn via EditableImage. The full uncompressed RGBA set is about 8.75 MiB before engine overhead. Low-memory failures log [LocalArt]. Countryballs can fall back to native circles and eyes. The low-memory path no longer attempts old remote IDs. Some icons may be blank if the image budget runs out.

No image imports are needed. To change an icon later, edit its PNG in design/sprites at the same dimensions, then run python3 design/pack.py with Pillow and libzstd before rebuilding. To regenerate all PNGs from scratch, run python3 design/draw.py first on Linux with the dependencies listed in its header. This overwrites custom PNGs. To regenerate the contact sheet, run python3 design/preview.py with DejaVu Sans Bold available. No art scripts are required to run the place.

## Source and build

The user-supplied RoEmpire archive provides the game code. The repository HEAD is 28daa1a3e64df69daf4894b2b79138ccded49bab. The October baseline contained 175 Luau files plus the earlier data modules for Arsenal, Countryball and Tutorial from c02b499. The head revisions of those names are distinct UI and map modules. manifest.json pairs each retained project module with its commit, rebuilt path and checksums.

The original upload had a flat directory. Folder assignments and StarterPlayer, server and lighting defaults were inferred from references in the code and the project layout of lukechatton/roworld at c422466fb9e56d20671a4e7b51c94afa3ab30853. The place is a reconstruction of the Studio container. No replacement game engine was written.

Modifications dated 18 December 2026 include resolving static path imports as Roblox instances, logging boot milestones, requesting chat collapsed on join with the default toggle available, and routing seven real-money purchase and subscription prompts through their existing unavailable paths. This build supersedes that temporary purchase block with the changes above.

Rebuild from this directory with Rojo 7.8.0.

    rojo build -o Ramascar-02.rbxlx

To verify the resulting place, use Python 3 and Lune 0.11.2 in the same directory.

    python3 audit.py
    lune run verify
    lune run verify-prices
    lune run verify-free
    lune run verify-ranks
    lune run verify-chat
    lune run verify-art

The headless tests substitute Roblox service methods for module loading, use local simulated peers and skip asynchronous UI tasks. They do not run the live Studio window, platform services, actual marketplace, or graphics and audio rendering. The source refers to external Roblox assets. Missing permissions may leave some graphics blank or sounds silent.

## Credits and license

© OpenFront and Contributors. RoWorld changes © 2026 Snick Co. RoEmpire changes © 2026 RoEmpire Studios. Independent local test with no official endorsement.

Original repository https://github.com/accgeminipro389/RoEmpire

See notes for the original README, the GPL text from its LICENSE file, and the upstream AGPL text with additional terms. The archived README and in-game notices state AGPL while the bundled original LICENSE uses GPL. Clarify applicable terms, credits, Roblox publishing permissions and asset rights before distributing or publishing.

## Map fix • 19 December 2026

This build changes the end of annexation. The existing threshold and normal neighbour assignments still apply. After the normal passes any remaining pockets or fully owned islands go to the attacker who triggered annexation. That attacker now gets elimination credit even if a third country received the last connected tile. A country still in play at 6% of its peak wears a scared expression. The X eyes are reserved for elimination. Name and troop labels hide as soon as the defeated plate starts its exit. Ship and munition icons use small owner bars beneath the image. Port and factory prices remain independent.

In Studio solo, Output and the client's Workspace MapCheck attribute show cumulative owner exits, local kills, received local elimination messages and conquest awards. The last three counters indicate simulation and client differences, spawned owners alive without tiles, and owners still alive after conquest. Output prints when a counter event occurs or every 300 simulation ticks. To read the latest value in the client command bar while playing, run

    print(workspace:GetAttribute("MapCheck"))

The monitor observes state only. Headless checks verify that messages reach the client. Physical Studio rendering and timing still need a playtest.

Run the existing tests and also

    lune run verify-elimination

The test first sets up a 45-tile island on the World map. It also checks a last tile transferred to a third party, a detached neutral-bordered pocket, and a direct one-tile attack through the client event path. The art test includes mocked owner strip and label cleanup checks.
