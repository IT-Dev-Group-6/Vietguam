-- GM_BENCH: samples scheduler drift + live group/unit counts every N seconds.
-- Also logs structured multiplayer/unit events to dcs.log so the parser can
-- correlate CPU/memory samples with activity bursts.
--
-- Log line formats:
--   GM_BENCH drift=0.041s groups=47 units=312 elapsed=123.4
--   GM_EVT time=123.4 type=PLAYER_ENTER_UNIT unit=Viper11 player=Tyler

local INTERVAL = 5 -- seconds between samples

local function _safe_name(obj)
	if not obj then
		return nil
	end

	local ok, value = pcall(function()
		if obj.getName then
			return obj:getName()
		end
		return nil
	end)
	if ok and value and value ~= "" then
		return value
	end

	ok, value = pcall(function()
		if obj.getTypeName then
			return obj:getTypeName()
		end
		return nil
	end)
	if ok and value and value ~= "" then
		return value
	end

	return nil
end

local function _player_name(unit)
	if not unit or not unit.getPlayerName then
		return nil
	end

	local ok, value = pcall(function()
		return unit:getPlayerName()
	end)
	if ok and value and value ~= "" then
		return value
	end

	return nil
end

local function _event_name(id)
	local map = {
		[world.event.S_EVENT_BIRTH] = "BIRTH",
		[world.event.S_EVENT_DEAD] = "DEAD",
		[world.event.S_EVENT_KILL] = "KILL",
		[world.event.S_EVENT_HIT] = "HIT",
		[world.event.S_EVENT_SHOT] = "SHOT",
		[world.event.S_EVENT_TAKEOFF] = "TAKEOFF",
		[world.event.S_EVENT_LAND] = "LAND",
		[world.event.S_EVENT_CRASH] = "CRASH",
		[world.event.S_EVENT_EJECTION] = "EJECTION",
		[world.event.S_EVENT_PLAYER_ENTER_UNIT] = "PLAYER_ENTER_UNIT",
		[world.event.S_EVENT_PLAYER_LEAVE_UNIT] = "PLAYER_LEAVE_UNIT",
		[world.event.S_EVENT_MISSION_START] = "MISSION_START",
		[world.event.S_EVENT_MISSION_END] = "MISSION_END",
	}
	return map[id] or ("EVENT_" .. tostring(id))
end

local function _weapon_name(event)
	if not event or not event.weapon then
		return nil
	end
	return _safe_name(event.weapon)
end

local function _unit_name(event)
	if not event or not event.initiator then
		return nil
	end
	return _safe_name(event.initiator)
end

local function _target_name(event)
	if not event or not event.target then
		return nil
	end
	return _safe_name(event.target)
end

local function _log_event(event)
	local ts = event and event.time or timer.getTime()
	local fields = {
		string.format("GM_EVT time=%.1f type=%s", ts, _event_name(event and event.id or -1)),
	}

	local unit = _unit_name(event)
	if unit then
		fields[#fields + 1] = "unit=" .. unit
	end

	local player = _player_name(event and event.initiator or nil)
	if player then
		fields[#fields + 1] = "player=" .. player
	end

	local target = _target_name(event)
	if target then
		fields[#fields + 1] = "target=" .. target
	end

	local weapon = _weapon_name(event)
	if weapon then
		fields[#fields + 1] = "weapon=" .. weapon
	end

	if event and event.place then
		local place = _safe_name(event.place)
		if place then
			fields[#fields + 1] = "place=" .. place
		end
	end

	env.info(table.concat(fields, " "))
end

local function _count()
	local groups, units = 0, 0
	for _, side in ipairs({ coalition.side.RED, coalition.side.BLUE, coalition.side.NEUTRAL }) do
		for _, g in ipairs(coalition.getGroups(side) or {}) do
			if g and g:isExist() and g:getSize() > 0 then
				groups = groups + 1
				units = units + g:getSize()
			end
		end
	end
	return groups, units
end

local _event_handler = {}

function _event_handler:onEvent(event)
	if not event or not event.id then
		return
	end

	_log_event(event)
end

env.info("GM_BENCH started")
world.addEventHandler(_event_handler)

local _expected = timer.getTime() + INTERVAL

local function _tick(_, t)
	local drift = t - _expected
	local ok, groups, units = pcall(_count)
	if ok then
		env.info(string.format("GM_BENCH drift=%.3fs groups=%d units=%d elapsed=%.1f", drift, groups, units, t))
	else
		env.error("GM_BENCH count failed: " .. tostring(groups))
	end
	_expected = _expected + INTERVAL
	return _expected
end

timer.scheduleFunction(_tick, nil, _expected)
