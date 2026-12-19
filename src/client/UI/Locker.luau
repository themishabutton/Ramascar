local LocalImages = require(script.Parent.Parent:WaitForChild("LocalImages"))
--!nonstrict
-- Modified 2026-12-18 for Studio playtesting. See StudioNotes in ServerStorage.
-- The Locker (2026-09-29: cosmetic loot boxes of territory skins and flags to unlock):
-- a modal from the title with the crate card on the left and what you own on the right.
--   crate card  the crate art, "a territory skin or a flag you don't own yet", the player's own odds
--               per rarity (Cosmetics.odds, shown before every purchase: Roblox's paid random items
--               rules), how many items they own, and the button: 15 Robux for the first crate, 49
--               after (Data/Products), "Open" while a bought crate waits; under it three crates for
--               less (Data/Products crate3, _pack_saving). Hidden where paid random
--               items are restricted (Session.inventory.crates_allowed, PolicyService on the server).
--   grid        Skins / Flags tabs: every item (owned bright, the rest dimmed as a preview of what a
--               crate can give); press an owned one to wear it, "None" to wear nothing. An exclusive
--               skin (Cosmetics.exclusives) shows only to its owner, first, "EXCLUSIVE" in pink.
--   reveal      after a crate opens: the item in its rarity's colour, Equip / Open another / Done.
-- The purchase goes like the takeover's (Takeover.luau): Roblox's prompt, the server stores the crate
-- (server/Purchases), the client opens it (Session.open_crate), the server rolls it.
-- Signals: closed.
local UITheme = require(script.Parent.UITheme)
local W = require(script.Parent.Widgets)
local GlassPanel = require(script.Parent.GlassPanel)
local UICtx = require(script.Parent.UICtx)
local Signal = UITheme.core("Signal")

local IS_ROBLOX = typeof(game) == "Instance"
local function shared(name: string): any
	if IS_ROBLOX then
		return require((game :: any):GetService("ReplicatedStorage"):WaitForChild("Airfront").Data[name]) :: any
	end
	return (require :: any)("../../shared/Data/" .. name)
end
local Cosmetics = shared("Cosmetics")

local Locker = W.class(W.Control)

Locker.TABS = { { "Skins", "skin" }, { "Flags", "flag" } }
Locker.SKIN_CARD = Vector2.new(116, 128)
Locker.FLAG_CARD = Vector2.new(104, 96)
Locker.GRID_SIZE = Vector2.new(560, 430)
Locker.CRATE_W = 250
--- the colour skins are previewed in (the player's own varies by match)
Locker.PREVIEW_COLOR = Color3.fromRGB(64, 132, 230)
Locker.PREVIEW_TILES = 24
Locker.CREDIT_WAIT_S = 30

local FONT = Font.new("rbxasset://fonts/families/SourceSansPro.json", Enum.FontWeight.Bold)
local FONT_M = Font.new("rbxasset://fonts/families/SourceSansPro.json", Enum.FontWeight.Medium)

local function c3(hex: number): Color3
	return Color3.fromRGB((hex // 65536) % 256, (hex // 256) % 256, hex % 256)
end

-- A skin's preview: its pattern in PREVIEW_COLOR over sand, the way the map draws it
-- (MapSurface: fill alpha 150, secondary Cosmetics.SECONDARY_ALPHA, a darker edge). Cached per skin.
local previews: { [string]: any } = {}
local function skin_preview(skin: any): any
	local cached = previews[skin.id]
	if cached ~= nil then
		return cached or nil
	end
	if not IS_ROBLOX then
		return nil
	end
	-- (a skin with several colours shows twice the tiles: its pattern is larger, as in the atlas)
	local n = if skin.colors ~= nil then Locker.PREVIEW_TILES * 2 else Locker.PREVIEW_TILES
	local ok, img = pcall(function()
		return game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(n, n) })
	end)
	if not ok or img == nil then
		previews[skin.id] = false
		return nil
	end
	local mask, mw, mh = Cosmetics.mask(skin)
	local c = Locker.PREVIEW_COLOR
	local r, g, b = c.R, c.G, c.B
	local sr, sg, sb = Cosmetics.secondary(skin, r, g, b)
	local tr, tg, tb = 221 / 255, 205 / 255, 160 / 255
	local a1, a2 = 150 / 255, Cosmetics.SECONDARY_ALPHA / 255
	local buf = buffer.create(n * n * 4)
	for y = 0, n - 1 do
		for x = 0, n - 1 do
			local cr, cg, cb, a
			if x == 0 or y == 0 or x == n - 1 or y == n - 1 then
				cr, cg, cb, a = r * 0.875, g * 0.875, b * 0.875, 1
			else
				local mx = bit32.rshift(x, skin.scale or 0) % mw
				local my = bit32.rshift(y, skin.scale or 0) % mh
				local k = buffer.readu8(mask, my * mw + mx)
				local kr, kg, kb
				if skin.colors ~= nil and k ~= 0 then
					kr, kg, kb = Cosmetics.color(skin, k)
				end
				if kr ~= nil then
					cr, cg, cb, a = kr, kg :: number, kb :: number, Cosmetics.skin_alpha(skin) / 255
				elseif k ~= 0 and skin.colors == nil then
					cr, cg, cb, a = sr, sg, sb, a2
				else
					cr, cg, cb, a = r, g, b, a1
				end
			end
			local k = (y * n + x) * 4
			buffer.writeu8(buf, k, math.floor((tr * (1 - a) + cr * a) * 255 + 0.5))
			buffer.writeu8(buf, k + 1, math.floor((tg * (1 - a) + cg * a) * 255 + 0.5))
			buffer.writeu8(buf, k + 2, math.floor((tb * (1 - a) + cb * a) * 255 + 0.5))
			buffer.writeu8(buf, k + 3, 255)
		end
	end
	local wrote = pcall(function()
		img:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), buf)
	end)
	previews[skin.id] = if wrote then img else false
	return if wrote then img else nil
end

--- Show item `it` in ImageLabel `img` (a skin's preview or a flag from its atlas).
local function show_item(img: ImageLabel, it: any)
	img.ImageRectOffset = Vector2.zero
	img.ImageRectSize = Vector2.zero
	img.ImageContent = Content.none
	img.Image = ""
	if it == nil then
		return
	end
	if it.kind == "flag" then
		img.ResampleMode = Enum.ResamplerMode.Default
		LocalImages.flag(img, it)
	else
		img.ResampleMode = Enum.ResamplerMode.Pixelated
		local ed = skin_preview(it)
		if ed ~= nil then
			img.ImageContent = Content.fromObject(ed)
		end
	end
end
Locker.show_item = show_item

function Locker.new(c: any)
	local self = setmetatable({}, Locker.__mt)
	W.Control._init(self)
	self.ctx = c
	self.closed = Signal.new()
	self.is_open = false
	self._tab = 1
	self._pending = nil
	self._cards = {}
	self:set_anchors_and_offsets_preset(W.PRESET_FULL_RECT)
	self:set_mouse_filter(W.MOUSE_STOP)
	self:set_visible(false)
	self._dim = W.ColorRect.new(UITheme.rgba(0.01, 0.015, 0.05, 0.78))
	self._dim:set_anchors_and_offsets_preset(W.PRESET_FULL_RECT)
	self._dim.gui_input:Connect(function(e)
		-- (a press on the window's own ground reaches the dim too: only one outside it closes)
		if
			e.pressed
			and not (self.opening ~= nil and self.opening.is_open)
			and not self._panel:has_global_point(e.global_position)
		then
			self:close()
		end
	end)
	self:add_child(self._dim)
	self._panel = GlassPanel.new(22.0, 20.0, 18, true, 34)
	self._panel:set_tint(UITheme.rgba(0.045, 0.065, 0.13, 0.96))
	self:add_child(self._panel)
	local v = UITheme.vbox(12)
	self._v = v
	self._panel:add_child(v)
	-- head: title, owned count, close
	local head = UITheme.hbox(12)
	local title = UITheme.label("LOCKER", 20, 800, UITheme.TEXT, 3)
	title.size_flags_vertical = W.SHRINK_CENTER
	head:add_child(title)
	self._count = UITheme.label("", 13, 600, UITheme.TEXT_2)
	self._count.size_flags_horizontal = W.EXPAND_FILL
	self._count.size_flags_vertical = W.SHRINK_CENTER
	head:add_child(self._count)
	local close = W.Button.new("", "GhostButton")
	close:set_icon("close")
	close.expand_icon = true
	close:set_min_size(Vector2.new(46, 46))
	close:add_theme_constant_override("icon_max_width", 32)
	close:add_theme_stylebox_override("normal", UITheme.empty_box(8, 8))
	close:add_theme_stylebox_override("hover", UITheme.flat(UITheme.FILL, 8, UITheme.CLEAR, 0, 8, 8))
	close.size_flags_vertical = W.SHRINK_CENTER
	close.pressed:Connect(function()
		self:close()
	end)
	head:add_child(close)
	v:add_child(head)
	-- body: crate card | tabs + grid
	local body = UITheme.hbox(16)
	self._body = body
	v:add_child(body)
	local right = UITheme.vbox(10)
	self._right = right
	body:add_child(right)
	local tabs = UITheme.hbox(6)
	self._tabs = {}
	for i, t in ipairs(Locker.TABS) do
		local chip = UITheme.button(t[1], "ChipButton", "", 32.0)
		chip.toggle_mode = true
		chip:set_font_size(12)
		chip:set_pressed_no_signal(i == self._tab)
		chip.pressed:Connect(function()
			self._tab = i
			for j, ch in ipairs(self._tabs) do
				ch:set_pressed_no_signal(j == i)
			end
			self:_rebuild()
		end)
		table.insert(self._tabs, chip)
		tabs:add_child(chip)
	end
	right:add_child(tabs)
	local host = W.Control.new()
	host:set_min_size(Locker.GRID_SIZE)
	host:set_mouse_filter(W.MOUSE_PASS)
	self._host = host
	right:add_child(host)
	local sf = Instance.new("ScrollingFrame")
	sf.Name = "LockerGrid"
	sf.BackgroundTransparency = 1
	sf.BorderSizePixel = 0
	sf.Size = UDim2.fromScale(1, 1)
	sf.ScrollBarThickness = 6
	sf.ScrollBarImageColor3 = Color3.new(1, 1, 1)
	sf.ScrollBarImageTransparency = 0.6
	sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sf.CanvasSize = UDim2.new(0, 0, 0, 0)
	sf.ScrollingDirection = Enum.ScrollingDirection.Y
	sf.ZIndex = 40
	sf.Parent = host.gui
	host:_part(sf, "ScrollBarImageTransparency", 0.4)
	self._sf = sf
	local grid = Instance.new("UIGridLayout")
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = sf
	self._grid = grid
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 2)
	pad.PaddingLeft = UDim.new(0, 2)
	pad.Parent = sf
	self._foot = UITheme.label("Flags: Wikimedia Commons (public domain)", 11, 500, UITheme.TEXT_3)
	v:add_child(self._foot)
	return self
end

--- The session's inventory, credits and crate answers (UIRoot.setup, when the session exists).
function Locker.bind(self, s: any)
	if s == nil or self._bound == s then
		return
	end
	self._bound = s
	if s.inventory_changed then
		s.inventory_changed:Connect(function()
			self:_on_inventory()
		end)
	end
end

function Locker._inv(self): any
	local s = self.ctx.session
	return if s ~= nil and s.inventory ~= nil
		then s.inventory
		else { owned = {}, equipped = {}, crates_bought = 0, crates_allowed = false }
end

function Locker._on_inventory(self)
	if self.is_open then self:_rebuild() end
end
function Locker.tick(self) end
function Locker._equipped(self, slot: string): string?
	local inv = self:_inv()
	return inv.equipped and inv.equipped[slot] or nil
end

function Locker._card(self, it: any, order: number, slot: string): TextButton
	local s = UITheme.scale
	local inv = self:_inv()
	local owned = it == nil or inv.owned[it.id] == true
	local equipped = if it == nil then self:_equipped(slot) == nil else self:_equipped(slot) == it.id
	local rar = if it ~= nil then Cosmetics.rarity(it.rarity) else nil
	local b = Instance.new("TextButton")
	b.Name = if it then it.id else "none"
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	b.BackgroundTransparency = 0.94
	b.LayoutOrder = order
	b.ZIndex = 41
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, math.floor(10 * s))
	corner.Parent = b
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = if equipped then UITheme.color3(UITheme.to_rgba(UITheme.AMBER)) else Color3.new(1, 1, 1)
	stroke.Transparency = if equipped then 0 else 0.88
	stroke.Thickness = if equipped then 2 else 1
	stroke.Parent = b
	local img = Instance.new("ImageLabel")
	img.Name = "Preview"
	img.BackgroundTransparency = 1
	img.ScaleType = Enum.ScaleType.Fit
	img.Position = UDim2.fromOffset(math.floor(10 * s), math.floor(10 * s))
	img.Size = UDim2.new(1, -math.floor(20 * s), 1, -math.floor(46 * s))
	img.ZIndex = 42
	img.Parent = b
	show_item(img, it)
	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.FontFace = FONT
	name.TextSize = math.floor(12 * s)
	name.TextColor3 = Color3.new(1, 1, 1)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.Text = if it then it.name else "None"
	name.Position = UDim2.new(0, math.floor(8 * s), 1, -math.floor(34 * s))
	name.Size = UDim2.new(1, -math.floor(16 * s), 0, math.floor(16 * s))
	name.ZIndex = 42
	name.Parent = b
	local sub = Instance.new("TextLabel")
	sub.BackgroundTransparency = 1
	sub.FontFace = FONT_M
	sub.TextSize = math.floor(10 * s)
	sub.TextColor3 = if equipped
		then UITheme.color3(UITheme.to_rgba(UITheme.AMBER))
		elseif rar and owned then c3(rar.color)
		else Color3.fromRGB(150, 158, 180)
	sub.Text = if equipped then "WEARING" elseif not owned then "LOCKED" elseif rar then string.upper(rar.name) else ""
	sub.Position = UDim2.new(0, math.floor(8 * s), 1, -math.floor(18 * s))
	sub.Size = UDim2.new(1, -math.floor(16 * s), 0, math.floor(12 * s))
	sub.ZIndex = 42
	sub.Parent = b
	local host = self._host
	host:_part(b, "BackgroundTransparency", 0.06)
	host:_part(stroke, "Transparency", 1 - stroke.Transparency)
	host:_part(img, "ImageTransparency", if owned then 1.0 else 0.3)
	host:_part(name, "TextTransparency", if owned then 1.0 else 0.45)
	host:_part(sub, "TextTransparency", 1.0)
	b.MouseEnter:Connect(function()
		host:_part(b, "BackgroundTransparency", 0.12)
	end)
	b.MouseLeave:Connect(function()
		host:_part(b, "BackgroundTransparency", 0.06)
	end)
	b.Activated:Connect(function()
		if not owned then
			self.ctx:sfx("deny", -6.0)
			return
		end
		local se = self.ctx.session
		if se ~= nil then
			self.ctx:sfx("click")
			se:equip(slot, if it then it.id else false)
		end
	end)
	b.Parent = self._sf
	return b
end

function Locker._rebuild(self)
	for _, b in self._cards do
		self._host:_drop_part(b)
		for _, d in b:GetDescendants() do
			self._host:_drop_part(d)
		end
		b:Destroy()
	end
	table.clear(self._cards)
	local s = UITheme.scale
	local slot = Locker.TABS[self._tab][2]
	local cell = if slot == "skin" then Locker.SKIN_CARD else Locker.FLAG_CARD
	if self.ctx.compact then
		cell *= 0.82
	end
	self._grid.CellSize = UDim2.fromOffset(math.floor(cell.X * s), math.floor(cell.Y * s))
	self._grid.CellPadding = UDim2.fromOffset(math.floor(8 * s), math.floor(8 * s))
	local inv = self:_inv()
	-- None first, then owned (by rarity, rarest first), then the rest
	local list = {}
	for _, it in Cosmetics.all() do
		if it.kind == slot then
			table.insert(list, it)
		end
	end
	-- (an exclusive only for whoever owns it: nobody else can get one; a shop flag once bought, the
	-- crate can't give one)
	for _, it in Cosmetics.exclusives() do
		if it.kind == slot and inv.owned[it.id] == true then
			table.insert(list, it)
		end
	end
	-- (a General skin once given: Data/Subscription)
	for _, it in Cosmetics.generals() do
		if it.kind == slot and inv.owned[it.id] == true then
			table.insert(list, it)
		end
	end
	for _, it in Cosmetics.shop_items() do
		if it.kind == slot and inv.owned[it.id] == true then
			table.insert(list, it)
		end
	end
	local rank = { exclusive = 0, general = 0, legendary = 1, epic = 2, rare = 3, common = 4 }
	table.sort(list, function(a, b)
		local oa, ob = inv.owned[a.id] == true, inv.owned[b.id] == true
		if oa ~= ob then
			return oa
		end
		local ra, rb = rank[a.rarity] or 9, rank[b.rarity] or 9
		if ra ~= rb then
			return ra < rb
		end
		return a.name < b.name
	end)
	table.insert(self._cards, self:_card(nil, 0, slot))
	for i, it in list do
		table.insert(self._cards, self:_card(it, i, slot))
	end
end

-- ---------------------------------------------------------------------------------------------
-- Open / close / layout
-- ---------------------------------------------------------------------------------------------

function Locker.open(self)
	if self.is_open then
		return
	end
	self.is_open = true
	self._count:set_text("All looks free")
	self:_rebuild()
	self:set_visible(true)
	self:apply_layout()
	self._panel:set_modulate_a(1.0)
	self._dim:set_modulate_a(0.0)
	W.fade(self._dim, 1.0, 0.2)
	UICtx.pop_in(self._panel, 0.0, 0.94, 0.3)
	self.ctx:sfx("open")
end

function Locker.close(self)
	if not self.is_open then
		return
	end
	self.is_open = false
	self.ctx:sfx("close")
	local t = self:create_tween():set_parallel(true)
	t:tween_property(self._dim, "modulate:a", 0.0, 0.15)
	t:tween_property(self._panel, "modulate:a", 0.0, 0.15)
	t:chain():tween_callback(function()
		if not self.is_open then
			self:set_visible(false)
		end
	end)
	self.closed:Fire()
end

function Locker.apply_layout(self)
	local ctx = self.ctx
	local area = ctx:clear_rect()
	local compact = ctx.compact
	local cw = 0
	self._foot:set_visible(not compact)
	self._panel:set_padding(if compact then 14 else 22, if compact then 10 else 20, if compact then 14 else 22, if compact then 10 else 20)
	self._v:set_separation(if compact then 8 else 12)
	local gw = math.clamp(area.Width - cw - 110, 300, Locker.GRID_SIZE.X)
	local gh = math.clamp(area.Height - (if compact then 120 else 170), 120, Locker.GRID_SIZE.Y)
	self._host:set_min_size(Vector2.new(gw, gh))
	local function over(): number
		return self._panel:get_combined_minimum_size().Y - (area.Height - 4)
	end
	if over() > 0 then
		self._host:set_min_size(Vector2.new(gw, math.max(100, gh - over())))
	end
	if self.is_open then
		self:_rebuild()
	end
	self:_center()
end

function Locker._center(self)
	local ctx = self.ctx
	local area = ctx:clear_rect()
	for _, pn in { self._panel } do
		local sz = pn:get_combined_minimum_size()
		local p = area.Min + (Vector2.new(area.Width, area.Height) - sz) * 0.5
		local y = math.max(p.Y, area.Min.Y + 4.0)
		local rp = Vector2.new(math.floor(p.X + 0.5), math.floor(y + 0.5))
		pn:set_offsets(rp.X, rp.Y, rp.X, rp.Y)
		pn:reset_size()
	end
end

return Locker
