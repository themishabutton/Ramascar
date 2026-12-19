--!strict
-- 2026-12-19. Local artwork uses the same buffer codec as the original terrain.
-- One allocation per distinct texture, shared between all labels. No asset upload or HTTP.
local root = game:GetService("ReplicatedStorage"):WaitForChild("Airfront")
local codec = require(root:WaitForChild("Core"):WaitForChild("MapCodec")) :: any
local service = game:GetService("AssetService")
local cache: {[string]: any} = {}
local active: {[any]: string} = setmetatable({}, { __mode = "k" }) :: any
local LocalImages = {}

function LocalImages.ours(key: string): boolean
	return string.sub(key, 1, 6) == "local:"
end

local function create(key: string)
	local name = string.sub(key, 7)
	local entry = assert(script:FindFirstChild(name), "unknown local sprite " .. name)
	local data = require(entry :: ModuleScript) :: any
	local pixels = codec.zstd_decompress(codec.b64decode(data.data))
	assert(buffer.len(pixels) == 4 * data.w * data.h, "incomplete RGBA data")
	local size = Vector2.new(data.w, data.h)
	local image = assert(service:CreateEditableImage({Size = size}), "editable image budget exhausted")
	image:WritePixelsBuffer(Vector2.zero, size, pixels)
	return {image = image, content = Content.fromObject(image)}
end

function LocalImages.get(key: string): any
	local v = cache[key]
	if v == nil then
		local ok, result = pcall(create, key)
		if not ok then
			warn("[LocalArt] " .. key .. " unavailable: " .. tostring(result))
			result = false
		end
		cache[key] = result
		v = result
	end
	return v
end

function LocalImages.set(label: any, key: string): boolean
	if not LocalImages.ours(key) then
		active[label] = nil
		label.Image = key
		return key ~= ""
	end
	if active[label] == key then return true end
	local entry = LocalImages.get(key)
	if not entry then
		active[label] = nil
		label.ImageContent = Content.none
		return false
	end
	label.ImageContent = entry.content
	active[label] = key
	return true
end

-- Use the embedded badges for both the wardrobe and match labels.
local Balls = require(root.Assets.CountryballFlags)
local Cosmetics = require(root.Data.Cosmetics)
function LocalImages.flag(img: any, it: any)
	local cell = it.code and Balls.balls[it.code]
	local key, x, y, w, h = Cosmetics.flag_big(it)
	if cell then
		key, x, y, w, h = Balls.atlases[cell.atlas], cell.x, cell.y, Balls.size, Balls.size
	end
	LocalImages.set(img, key)
	img.ImageRectOffset = Vector2.new(x,y)
	img.ImageRectSize = Vector2.new(w,h)
end
return LocalImages
