--!strict
-- Only playable buttons occupy tray space.
local TrayFit = {}

--- A phone tray slot: its usual width, and the narrowest it gets.
TrayFit.SLOT_MAX = 60.0
TrayFit.SLOT_MIN = 54.0
--- Gap between slots: the usual one, and the one of a tight row.
TrayFit.SEP = 8.0
TrayFit.SEP_TIGHT = 5.0
--- What a row holds besides its slots: the divider before the nukes and the tray's padding.
TrayFit.CHROME = 33.0
function TrayFit.fit(avail: number, slots: number, _locked: number)
	local function fits(width, sep)
		return slots * width + (slots - 1) * sep + TrayFit.CHROME <= avail
	end
	local w, gap = TrayFit.SLOT_MAX, TrayFit.SEP
	if not fits(w, gap) then
		gap = TrayFit.SEP_TIGHT
		while w > TrayFit.SLOT_MIN and not fits(w,gap) do w -= 1 end
	end
	local two = not fits(w,gap)
	if two then
		w = math.clamp(math.floor((avail - TrayFit.CHROME - 6 * gap) / 7),TrayFit.SLOT_MIN,TrayFit.SLOT_MAX)
	end
	return {slot_w=w,sep=gap,two_rows=two}
end
return TrayFit
