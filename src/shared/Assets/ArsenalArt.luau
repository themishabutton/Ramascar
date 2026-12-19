-- 2026-12-19: local art replacements, see design/index.json.
-- The Arsenal's art (Data/Arsenal): white interface masks and the shop cards' renders (its
-- structures' map plates and glyphs are in Assets/MapSprites with every other structure's).
return {
	ui = {
		artillery = "",
		airfield = "",
		railgun = "",
		mega = "",
		scatter = "",
		reinforce = "",
		airstrike = "",
		slug = "",
		star = "",
		lock = "",
		reload = "",
		arsenal = "",
	},
	--- the shop cards' item renders (Data/Arsenal item key -> image; models of military hardware
	--- generated in Studio, photographed and cut out by tools/assets/make_arsenal_renders.py):
	--- { id, w, h }
	renders = {
		airfield = { id = "local:airfield", w = 80, h = 80 },
		artillery = { id = "local:artillery", w = 80, h = 80 },
		mega = { id = "local:atom", w = 80, h = 80 },
		railgun = { id = "local:railgun", w = 80, h = 80 },
		reinforce = { id = "local:troops", w = 80, h = 80 },
		reload2x = { id = "local:clock", w = 80, h = 80 },
		scatter = { id = "local:mirv", w = 80, h = 80 },
		stars2x = { id = "local:star", w = 80, h = 80 },
	},
}
