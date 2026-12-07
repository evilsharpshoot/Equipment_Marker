
-- Equipment Marker
-- WoW Forever 1.60.1

local DEFAULT_HIGHLIGHT = "Interface\\Buttons\\ButtonHilight-Square"

local markedItems = {}
local hookedFrames = {}

-- Scan all equipment sets.
local function RefreshEquipmentSets()
    wipe(markedItems)

    if not C_EquipmentSet or not EquipmentManager_GetLocationData then
        print("|cffff0000Equipment Marker: Required API unavailable.|r")
        return
    end

    for _, setID in ipairs(C_EquipmentSet.GetEquipmentSetIDs()) do
        local _, icon = C_EquipmentSet.GetEquipmentSetInfo(setID)
        local locations = C_EquipmentSet.GetItemLocations(setID)

        if locations then
            for _, location in pairs(locations) do
                -- -1, 0 and 1 are special values, not item locations.
                if type(location) == "number" and location > 1 then
                    local data = EquipmentManager_GetLocationData(location)

                    if data and data.isPlayer and data.isBags
                        and data.bag ~= nil and data.slot ~= nil then

                        markedItems[data.bag] =
                            markedItems[data.bag] or {}

                        markedItems[data.bag][data.slot] =
                            markedItems[data.bag][data.slot] or icon
                    end
                end
            end
        end
    end
end


-- Update one bag button with a separate equipment-set icon overlay.

-- Update one bag button with a clean custom border.
local function UpdateButton(button)
    if not button or not button.GetBagID then
        return
    end

    local bagID = button:GetBagID()
    local slotID = button:GetID()

    if bagID == nil or slotID == nil then
        return
    end

    local icon = markedItems[bagID]
        and markedItems[bagID][slotID]

    if not button.EquipmentSetMarker then
        local marker = CreateFrame("Frame", nil, button)
        marker:SetAllPoints(button)
        marker:SetFrameLevel(button:GetFrameLevel() + 10)
        marker.fill = marker:CreateTexture(nil, "BACKGROUND")
        marker.fill:SetTexture("Interface\\Buttons\\WHITE8X8")
        marker.fill:SetAllPoints(marker)
        marker.fill:SetVertexColor(1, 0, 0, 0.18)

        local thickness = 2
        local inset = 2

        local function MakeEdge(point, relativePoint, width, height)
            local texture = marker:CreateTexture(nil, "OVERLAY")
            texture:SetTexture("Interface\\Buttons\\WHITE8X8")
            texture:SetVertexColor(1, 0, 0, 1)
            texture:SetPoint(point, marker, relativePoint, 0, 0)
            texture:SetSize(width, height)
            return texture
        end

        marker.edges = {
            MakeEdge("TOP", "TOP",  button:GetWidth() - inset * 2, thickness),
            MakeEdge("BOTTOM", "BOTTOM", button:GetWidth() - inset * 2, thickness),
            MakeEdge("LEFT", "LEFT", thickness, button:GetHeight() - inset * 2),
            MakeEdge("RIGHT", "RIGHT", thickness, button:GetHeight() - inset * 2),
        }

        for _, edge in ipairs(marker.edges) do
            edge:ClearAllPoints()
        end

        marker.edges[1]:SetPoint("TOPLEFT", marker, "TOPLEFT", inset, -inset)
        marker.edges[1]:SetPoint("TOPRIGHT", marker, "TOPRIGHT", -inset, -inset)

        marker.edges[2]:SetPoint("BOTTOMLEFT", marker, "BOTTOMLEFT", inset, inset)
        marker.edges[2]:SetPoint("BOTTOMRIGHT", marker, "BOTTOMRIGHT", -inset, inset)

        marker.edges[3]:SetPoint("TOPLEFT", marker, "TOPLEFT", inset, -inset)
        marker.edges[3]:SetPoint("BOTTOMLEFT", marker, "BOTTOMLEFT", inset, inset)

        marker.edges[4]:SetPoint("TOPRIGHT", marker, "TOPRIGHT", -inset, -inset)
        marker.edges[4]:SetPoint("BOTTOMRIGHT", marker, "BOTTOMRIGHT", -inset, inset)

        button.EquipmentSetMarker = marker
    end

    if icon then
        button.EquipmentSetMarker:Show()
    else
        button.EquipmentSetMarker:Hide()
    end
end


-- Update every button in a bag frame.
local function UpdateFrame(frame)
    if not frame or not frame.EnumerateValidItems then
        return
    end

    for _, button in frame:EnumerateValidItems() do
        UpdateButton(button)
    end
end

-- Hook each individual bag frame.
local function HookFrame(frame)
    if not frame or hookedFrames[frame] then
        return
    end

    hookedFrames[frame] = true

    if frame.UpdateItems then
        hooksecurefunc(frame, "UpdateItems", function(self)
            UpdateFrame(self)
        end)
    end
end

-- Find and hook all bag frames.
local function InstallHooks()
    HookFrame(ContainerFrameCombinedBags)

    local container = ContainerFrameContainer

    if container and container.ContainerFrames then
        for _, frame in ipairs(container.ContainerFrames) do
            HookFrame(frame)
        end
    end
end

-- Refresh everything.
local function Refresh()
    RefreshEquipmentSets()
    InstallHooks()

    UpdateFrame(ContainerFrameCombinedBags)

    local container = ContainerFrameContainer

    if container and container.ContainerFrames then
        for _, frame in ipairs(container.ContainerFrames) do
            UpdateFrame(frame)
        end
    end
end

-- Events.
local eventFrame = CreateFrame("Frame")

eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("EQUIPMENT_SETS_CHANGED")
eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")

eventFrame:SetScript("OnEvent", function()
    Refresh()
end)

