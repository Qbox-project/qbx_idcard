local provider = {}

local UNUSED <const> = [[
    `used_at` < (CURRENT_TIMESTAMP - INTERVAL ? MINUTE)
    AND NOT EXISTS (SELECT 1 FROM `qbx_idcard_cards` c WHERE c.`photo_id` = `qbx_idcard_photo_store`.`id`)
    AND NOT EXISTS (SELECT 1 FROM `qbx_idcard_profiles` p WHERE p.`photo_id` = `qbx_idcard_photo_store`.`id`)
]]

---@param body string base64 image bytes
---@param mime string
---@param bytes integer
---@return integer?
function provider.put(body, mime, bytes)
    local id = MySQL.insert.await([[
        INSERT INTO `qbx_idcard_photo_store` (`hash`, `mime`, `bytes`, `data`)
        VALUES (UNHEX(SHA2(FROM_BASE64(?), 256)), ?, ?, FROM_BASE64(?))
        ON DUPLICATE KEY UPDATE `id` = LAST_INSERT_ID(`id`), `used_at` = CURRENT_TIMESTAMP
    ]], { body, mime, bytes, body })

    return tonumber(id)
end

---@param id integer
---@return string?, string?
function provider.get(id)
    local row = MySQL.single.await('SELECT `mime`, TO_BASE64(`data`) AS `data` FROM `qbx_idcard_photo_store` WHERE `id` = ?', { id })
    if not row or type(row.data) ~= 'string' then return end

    return (row.data:gsub('%s', '')), row.mime
end

---@param id integer
---@return boolean
function provider.exists(id)
    return MySQL.scalar.await('SELECT 1 FROM `qbx_idcard_photo_store` WHERE `id` = ?', { id }) ~= nil
end

---@param graceMinutes integer
---@param limit integer
---@return integer removed
---@return integer found photos that were unused when the search ran
function provider.collect(graceMinutes, limit)
    -- A DELETE that searches the whole table locks it and keeps new cards waiting.
    local rows = MySQL.query.await(('SELECT `id` FROM `qbx_idcard_photo_store` WHERE %s LIMIT ?'):format(UNUSED), { graceMinutes, limit })
    if not rows or #rows == 0 then return 0, 0 end

    local ids = {}
    for i = 1, #rows do ids[i] = rows[i].id end

    local removed = MySQL.update.await(('DELETE FROM `qbx_idcard_photo_store` WHERE `id` IN (?) AND %s'):format(UNUSED), { ids, graceMinutes }) or 0

    return removed, #ids
end

-- The previous in-hand PR used this table; keep it for lazy conversion.
local hasLegacy

---@return boolean
local function hasOldTable()
    if hasLegacy == nil then
        hasLegacy = MySQL.scalar.await('SELECT 1 FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = ?', { 'qbx_idcard_photos' }) ~= nil
    end

    return hasLegacy
end

---@param cardId string
---@return { citizenid: string, photo: string }?
function provider.oldCard(cardId)
    if not hasOldTable() then return end

    return MySQL.single.await('SELECT `citizenid`, `photo` FROM `qbx_idcard_photos` WHERE `card_id` = ?', { cardId })
end

---@param citizenid string
function provider.forgetOldCards(citizenid)
    if not hasOldTable() then return end

    MySQL.update.await('DELETE FROM `qbx_idcard_photos` WHERE `citizenid` = ?', { citizenid })
end

return provider
