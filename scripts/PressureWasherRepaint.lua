--
-- PressureWasherRepaint
--
-- While the hand-held pressure washer lance is spraying a vehicle, the paint
-- wear (scratches) on that vehicle is gradually removed as well as the dirt.
-- A small HUD shows how much dirt and paint wear is left on the vehicle.
--
-- How it works: the base game lance (HandToolHPWLance) runs its washing in
-- onUpdate on the server and stores the vehicle it is aimed at in
-- spec.targetedVehicleId. This script wraps that onUpdate: it scales the
-- vehicle's wash time by its size while the game washes it, then lowers the
-- vehicle's paint wear, which the game already syncs and saves.
--

PressureWasherRepaint = {}

---------------------------------------------------------------------------
-- Settings
---------------------------------------------------------------------------

-- Seconds of continuous spraying to take a vehicle from 100% worn to fresh paint.
-- With size-based times on, this is the time for a vehicle of REFERENCE_AREA.
PressureWasherRepaint.REPAINT_SECONDS = 30

-- Size-based washing: bigger equipment takes longer, smaller equipment is quicker.
-- The size is the vehicle's outer surface area worked out from its width, length
-- and height in metres, compared with REFERENCE_AREA.
PressureWasherRepaint.SIZE_AFFECTS_REPAINT = true
PressureWasherRepaint.SIZE_AFFECTS_DIRT = true

-- How fast dirt washes off, on top of the size scaling. Does not change repaint.
-- 1 = normal, 2 = twice as fast, 0.5 = takes twice as long.
PressureWasherRepaint.WASH_SPEED_MULTIPLIER = 1
PressureWasherRepaint.REFERENCE_AREA = 70     -- m2, roughly a mid-size tractor (2.5 x 5 x 3 m)
PressureWasherRepaint.SIZE_MIN_FACTOR = 0.15  -- quickest a small item can be (0.15 = 15% of normal time)
PressureWasherRepaint.SIZE_MAX_FACTOR = 4     -- slowest a huge item can be (4 = four times normal time)

-- Share of the normal workshop repaint price to charge while repainting.
-- 0 = free, 1 = same as the workshop, 0.5 = half price.
PressureWasherRepaint.COST_FACTOR = 0

-- true = paint is only restored once the vehicle is (almost) clean.
PressureWasherRepaint.REQUIRE_CLEAN = false

-- How far you can walk from the washer with the lance. 1 = default, 2 = twice as far.
PressureWasherRepaint.HOSE_REACH_MULTIPLIER = 2

-- How far the water jet reaches from the nozzle. 1 = default.
PressureWasherRepaint.SPRAY_DISTANCE_MULTIPLIER = 1

-- HUD
PressureWasherRepaint.HUD_ENABLED = true
PressureWasherRepaint.HUD_X = 0.5        -- screen position of the HUD centre, 0 = left, 1 = right
PressureWasherRepaint.HUD_Y = 0.24       -- 0 = bottom, 1 = top
PressureWasherRepaint.HUD_LINGER_MS = 600 -- how long the HUD stays after you stop aiming at the vehicle
PressureWasherRepaint.HUD_SHOW_SIZE = true -- show the size factor next to the vehicle name

---------------------------------------------------------------------------

PressureWasherRepaint.hudVehicleId = nil
PressureWasherRepaint.hudTimer = 0

---------------------------------------------------------------------------
-- Washing hook
---------------------------------------------------------------------------

function PressureWasherRepaint.onLanceUpdate(lance, dt)
    local spec = lance.spec_highPressureWasherLance
    if spec == nil then
        return
    end

    if not lance.pwrReachApplied then
        lance.pwrReachApplied = true
        PressureWasherRepaint.applyReach(lance, spec)
    end

    if not spec.isActivated or spec.targetedVehicleId == nil then
        return
    end

    local player = lance:getCarryingPlayer()
    if player == nil then
        return
    end

    -- Remember the target for the HUD, only for the player holding this lance.
    if player.isOwner then
        PressureWasherRepaint.hudVehicleId = spec.targetedVehicleId
        PressureWasherRepaint.hudTimer = PressureWasherRepaint.HUD_LINGER_MS
    end

    -- Wear is server-authoritative, the same as the washing itself.
    if not lance.isServer then
        return
    end

    local vehicle = NetworkUtil.getObject(spec.targetedVehicleId)
    if vehicle == nil or not PressureWasherRepaint.needsRepaint(vehicle) then
        return -- no paint wear on this vehicle, or paint is already perfect
    end

    if PressureWasherRepaint.REQUIRE_CLEAN then
        local dirt = PressureWasherRepaint.getDirt(vehicle)
        if dirt ~= nil and dirt > 0.05 then
            return
        end
    end

    local seconds = PressureWasherRepaint.REPAINT_SECONDS
    if PressureWasherRepaint.SIZE_AFFECTS_REPAINT then
        seconds = seconds * PressureWasherRepaint.getSizeFactor(vehicle)
    end
    local amount = dt / (seconds * 1000)
    local costFactor = PressureWasherRepaint.COST_FACTOR

    if costFactor > 0 and vehicle.getRepaintPrice ~= nil then
        local priceBefore = vehicle:getRepaintPrice()
        PressureWasherRepaint.reduceWear(vehicle, amount)
        local cost = (priceBefore - vehicle:getRepaintPrice()) * costFactor

        if cost > 0 then
            g_currentMission:addMoney(-cost, player.farmId, MoneyType.VEHICLE_REPAIR)
        end
    else
        PressureWasherRepaint.reduceWear(vehicle, amount)
    end
end

-- True while any part of the vehicle still has paint wear. This looks at the
-- individual parts instead of the vehicle's total, because the game only
-- refreshes the total in steps and it can be left showing 1-2%.
function PressureWasherRepaint.needsRepaint(vehicle)
    local spec = vehicle.spec_wearable
    if spec == nil or spec.wearableNodes == nil or vehicle.setNodeWearAmount == nil then
        return false
    end

    for _, nodeData in ipairs(spec.wearableNodes) do
        if (nodeData.wearAmount or 0) > 0 or (nodeData.wearAmountSent or 0) > 0 then
            return true
        end
    end

    return false
end

-- Lowers the paint wear of every part. When a part reaches zero the update is
-- forced, so the look, the total and multiplayer clients all end on exactly 0%.
function PressureWasherRepaint.reduceWear(vehicle, amount)
    for _, nodeData in ipairs(vehicle.spec_wearable.wearableNodes) do
        local newAmount = (nodeData.wearAmount or 0) - amount
        if newAmount <= 0 then
            if (nodeData.wearAmount or 0) > 0 or (nodeData.wearAmountSent or 0) > 0 then
                vehicle:setNodeWearAmount(nodeData, 0, true)
            end
        else
            vehicle:setNodeWearAmount(nodeData, newAmount)
        end
    end
end

---------------------------------------------------------------------------
-- Size-based washing time
---------------------------------------------------------------------------

-- How long this vehicle takes compared with a vehicle of REFERENCE_AREA.
-- Worked out once per vehicle and remembered.
function PressureWasherRepaint.getSizeFactor(vehicle)
    if vehicle.pwrSizeFactor ~= nil then
        return vehicle.pwrSizeFactor
    end

    local factor = 1
    local size = vehicle.size
    if type(size) == "table" and type(size.width) == "number" and type(size.length) == "number" then
        local w = math.max(size.width, 0.3)
        local l = math.max(size.length, 0.3)
        local h = 2.5
        if type(size.height) == "number" and size.height > 0 then
            h = size.height
        end
        local area = 2 * (w * l + w * h + l * h)
        factor = area / PressureWasherRepaint.REFERENCE_AREA
        factor = math.max(PressureWasherRepaint.SIZE_MIN_FACTOR, math.min(PressureWasherRepaint.SIZE_MAX_FACTOR, factor))
    end

    vehicle.pwrSizeFactor = factor
    return factor
end

-- Wraps the base game lance update. While the game washes the targeted vehicle
-- this frame, that vehicle's wash duration is temporarily scaled by its size
-- and by WASH_SPEED_MULTIPLIER, then put back exactly as it was.
function PressureWasherRepaint.onLanceUpdateWrapped(lance, superFunc, dt)
    local vehicle = nil
    local spec = lance.spec_highPressureWasherLance

    local speed = PressureWasherRepaint.WASH_SPEED_MULTIPLIER
    if type(speed) ~= "number" or speed <= 0 then
        speed = 1
    end
    local scaleDirt = PressureWasherRepaint.SIZE_AFFECTS_DIRT or speed ~= 1

    if scaleDirt and lance.isServer and spec ~= nil
        and spec.isActivated and spec.targetedVehicleId ~= nil then
        vehicle = NetworkUtil.getObject(spec.targetedVehicleId)
        if vehicle ~= nil and vehicle.getWashDuration == nil then
            vehicle = nil
        end
    end

    if vehicle == nil then
        superFunc(lance, dt)
    else
        local ownFunc = rawget(vehicle, "getWashDuration")
        local baseFunc = vehicle.getWashDuration
        local factor = 1 / speed
        if PressureWasherRepaint.SIZE_AFFECTS_DIRT then
            factor = factor * PressureWasherRepaint.getSizeFactor(vehicle)
        end

        vehicle.getWashDuration = function(self, ...)
            return baseFunc(self, ...) * factor
        end

        local ok, err = pcall(superFunc, lance, dt)
        vehicle.getWashDuration = ownFunc -- nil restores the shared version

        if not ok then
            error(err, 0)
        end
    end

    PressureWasherRepaint.onLanceUpdate(lance, dt)
end

---------------------------------------------------------------------------
-- Hose reach
---------------------------------------------------------------------------

-- Runs once per lance. Scales the spray distance and the tether (hose) range.
function PressureWasherRepaint.applyReach(lance, spec)
    local sprayMult = PressureWasherRepaint.SPRAY_DISTANCE_MULTIPLIER
    if sprayMult ~= 1 and type(spec.washDistance) == "number" then
        spec.washDistance = spec.washDistance * sprayMult
    end

    local mult = PressureWasherRepaint.HOSE_REACH_MULTIPLIER
    if mult == 1 then
        return
    end

    -- Find the tether data of the lance.
    local tether = lance.spec_tethered
    if tether == nil then
        for key, value in pairs(lance) do
            if type(key) == "string" and type(value) == "table" and key:sub(1, 5) == "spec_" and key:lower():find("tether") ~= nil then
                tether = value
                break
            end
        end
    end

    if tether == nil then
        print("Warning: PressureWasherRepaint found no tether data on the lance - hose reach unchanged")
        return
    end

    -- Scale every range-like number in it (squared values by the square).
    local count = 0
    for key, value in pairs(tether) do
        if type(key) == "string" and type(value) == "number" then
            local lower = key:lower()
            if lower:find("range") ~= nil or lower:find("distance") ~= nil or lower:find("length") ~= nil then
                local factor = mult
                if lower:find("sq") ~= nil then
                    factor = mult * mult
                end
                tether[key] = value * factor
                count = count + 1
                print(string.format("PressureWasherRepaint: hose %s %.2f -> %.2f", key, value, tether[key]))
            end
        end
    end

    if count == 0 then
        print("Warning: PressureWasherRepaint found no range values in the lance tether data - hose reach unchanged")
    end
end

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------

-- Dirt on the vehicle from 0 to 1, or nil if the vehicle cannot get dirty.
function PressureWasherRepaint.getDirt(vehicle)
    if vehicle.getDirtAmount ~= nil then
        return vehicle:getDirtAmount()
    end

    local spec = vehicle.spec_washable
    if spec ~= nil and spec.washableNodes ~= nil and #spec.washableNodes > 0 then
        local sum = 0
        for _, nodeData in ipairs(spec.washableNodes) do
            sum = sum + (nodeData.dirtAmount or 0)
        end
        return sum / #spec.washableNodes
    end

    return nil
end

-- Paint wear on the vehicle from 0 to 1, or nil if the vehicle has no wear.
function PressureWasherRepaint.getWear(vehicle)
    local spec = vehicle.spec_wearable
    if spec ~= nil and spec.wearableNodes ~= nil and #spec.wearableNodes > 0 then
        local sum = 0
        for _, nodeData in ipairs(spec.wearableNodes) do
            sum = sum + (nodeData.wearAmount or 0)
        end
        return sum / #spec.wearableNodes
    end
    if vehicle.getWearTotalAmount ~= nil then
        return vehicle:getWearTotalAmount()
    end
    return nil
end

---------------------------------------------------------------------------
-- HUD
---------------------------------------------------------------------------

-- Translated text from translations/translation_xx.xml, or English if missing.
function PressureWasherRepaint.getText(key, fallback)
    if g_i18n ~= nil and g_i18n.hasText ~= nil and g_i18n:hasText(key) then
        return g_i18n:getText(key)
    end
    return fallback
end

function PressureWasherRepaint:update(dt)
    if PressureWasherRepaint.hudTimer > 0 then
        PressureWasherRepaint.hudTimer = PressureWasherRepaint.hudTimer - dt
        if PressureWasherRepaint.hudTimer <= 0 then
            PressureWasherRepaint.hudVehicleId = nil
        end
    end
end

local function drawBar(x, y, width, height, value, r, g, b)
    if drawFilledRect == nil then
        return
    end
    drawFilledRect(x, y, width, height, 0, 0, 0, 0.6)
    if value > 0 then
        drawFilledRect(x, y, width * math.min(value, 1), height, r, g, b, 1)
    end
end

function PressureWasherRepaint:draw()
    if not PressureWasherRepaint.HUD_ENABLED or PressureWasherRepaint.hudVehicleId == nil then
        return
    end
    if g_gui ~= nil and g_gui.getIsGuiVisible ~= nil and g_gui:getIsGuiVisible() then
        return
    end

    local vehicle = NetworkUtil.getObject(PressureWasherRepaint.hudVehicleId)
    if vehicle == nil then
        return
    end

    local dirt = PressureWasherRepaint.getDirt(vehicle)
    local wear = PressureWasherRepaint.getWear(vehicle)
    if dirt == nil and wear == nil then
        return
    end

    local textSize = 0.016
    if getCorrectTextSize ~= nil then
        textSize = getCorrectTextSize(0.016)
    end

    local lineHeight = textSize * 1.9
    local barWidth = 0.16
    local barHeight = textSize * 0.35
    local centerX = PressureWasherRepaint.HUD_X
    local barX = centerX - barWidth * 0.5
    local y = PressureWasherRepaint.HUD_Y

    -- background panel
    if drawFilledRect ~= nil then
        local lines = 1 + (dirt ~= nil and 1 or 0) + (wear ~= nil and 1 or 0)
        local pad = textSize * 0.6
        drawFilledRect(barX - pad, y - (lines - 1) * lineHeight - barHeight - pad * 1.5, barWidth + pad * 2, lines * lineHeight + pad * 2, 0, 0, 0, 0.45)
    end

    setTextAlignment(RenderText.ALIGN_CENTER)
    setTextColor(1, 1, 1, 1)

    -- vehicle name
    local name = nil
    if vehicle.getFullName ~= nil then
        name = vehicle:getFullName()
    elseif vehicle.getName ~= nil then
        name = vehicle:getName()
    end
    if name ~= nil and PressureWasherRepaint.HUD_SHOW_SIZE then
        local sizeText = string.format(PressureWasherRepaint.getText("pwr_hud_size", "size %.1fx"), PressureWasherRepaint.getSizeFactor(vehicle))
        name = string.format("%s  (%s)", name, sizeText)
    end
    if name ~= nil then
        setTextBold(true)
        renderText(centerX, y, textSize, name)
        setTextBold(false)
    end

    if dirt ~= nil then
        y = y - lineHeight
        renderText(centerX, y, textSize, string.format(PressureWasherRepaint.getText("pwr_hud_dirt", "Dirt left: %d%%"), math.ceil(dirt * 100 - 0.001)))
        drawBar(barX, y - barHeight * 1.6, barWidth, barHeight, dirt, 0.55, 0.36, 0.17)
    end

    if wear ~= nil then
        y = y - lineHeight
        renderText(centerX, y, textSize, string.format(PressureWasherRepaint.getText("pwr_hud_repaint", "Repaint needed: %d%%"), math.ceil(wear * 100 - 0.001)))
        drawBar(barX, y - barHeight * 1.6, barWidth, barHeight, wear, 0.85, 0.65, 0.1)
    end

    setTextAlignment(RenderText.ALIGN_LEFT)
    setTextColor(1, 1, 1, 1)
end

---------------------------------------------------------------------------
-- Setup
---------------------------------------------------------------------------

if HandToolHPWLance ~= nil and HandToolHPWLance.onUpdate ~= nil then
    HandToolHPWLance.onUpdate = Utils.overwrittenFunction(HandToolHPWLance.onUpdate, PressureWasherRepaint.onLanceUpdateWrapped)
    addModEventListener(PressureWasherRepaint)
    print("PressureWasherRepaint: hooked into the pressure washer lance")
else
    print("Warning: PressureWasherRepaint could not find HandToolHPWLance.onUpdate - mod is inactive")
end
