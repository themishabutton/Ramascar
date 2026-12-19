# Ramascar 02 • release review • 19 December 2026

Private review build. No authorization from upstream or Roblox is implied.

## Source evidence

The supplied [RoEmpire snapshot](https://github.com/accgeminipro389/RoEmpire/tree/28daa1a3e64df69daf4894b2b79138ccded49bab) identifies AGPLv3 in its README and excludes artwork, sounds and other assets. Its LICENSE contains GPLv3. Both texts and the upstream additional terms are retained here. This conflict does not establish dual licensing or a choice of terms. Copyright notices remain in the title and credits. Keep the no-warranty and modification notices. This is independent of the original developers.

Under the [AGPL](https://opensource.org/license/agpl-3-0) section 13, provide the complete corresponding source of the running modified version, free to remote players, with a prominent offer. Maintain a public tag per released version with source, build scripts, data, generators, license texts and notices. The in-game credit currently names the upstream repository. Update the source offer to the verified public version before release using a Roblox-permitted method. A private backup cannot satisfy public access.

The [Roblox terms for Switzerland](https://en.help.roblox.com/hc/en-gb/articles/52986395990932-Roblox-Terms-of-Use-for-the-European-Economic-Area-the-United-Kingdom-and-Switzerland) include creator grants that allow sublicensing. Section 2 of each bundled license disallows sublicensing and provides downstream rights directly. Confirm the scope of the creator grant for this code or obtain a platform exception from the parties with authority over all relevant contributions. This is an unresolved compatibility question. Resolve before uploading, including privately. Roblox's technical publishing workflow cannot establish copyright permission.

## Asset checks

The build audit rejects numeric rbxassetid URLs. Built-in platform content and player avatars remain. Retired IDs in design/index.json and logged-ids.txt document past failures only. Source code, map data and cosmetic patterns still derive from supplied scripts. Confirm which embedded data the maintainers classify as licensed code. Noto Emoji attribution is in design/Noto-emoji-notices.txt. Verify new promotional art separately. Do not use the original logo. For any future restricted assets see [Roblox asset privacy](https://create.roblox.com/docs/projects/assets/privacy).

## Draft for maintainers, unsent

Could you confirm whether the Luau files at RoEmpire commit 28daa1a are GPLv3 or AGPLv3, and whether the embedded map data and cosmetic definitions are included? The README and LICENSE differ. Do you have a written exception covering the Roblox Creator Terms for downstream modified versions, including the OpenFront and RoWorld contributions? If so, could you point us to the applicable terms or the maintainers authorized to confirm them? We plan to preserve notices and offer complete corresponding source for our independent version.

## Platform checks

Review [Roblox release requirements](https://create.roblox.com/docs/production/publishing/publish-games-and-places) and [EditableImage](https://create.roblox.com/docs/reference/engine/classes/EditableImage). Check eligibility and enable Mesh / Image APIs in Creator Dashboard. Keep third-party HTTP off. Test at least two real accounts on opposing sides through a full match, hub return and rejoin. Verify exactly one credit, no credit for solo and no vanished or oversized labels on a low-end device.
