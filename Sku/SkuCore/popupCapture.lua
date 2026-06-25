--[[
  SkuCore\popupCapture.lua  —  DIAGNOSTIC: capture stray popups / "out of date"
  addon nags and where they came from.

  WHY
  ---
  Some external addon shows a German nag ("dieses Addon wurde deaktiviert, neue
  Version installieren") during certain actions (e.g. a big auction multisell).
  It is NOT a Blizzard ADDON_ACTION_FORBIDDEN dialog (SkuErrorLog already logs
  those and caught none) and NOT Sku's own code. The likely sources are DBM's
  self-disable reminder or !BugGrabber's "too many errors" throttle — both of
  which print to the CHAT FRAME, not via StaticPopup. So we hook BOTH paths and
  log them through the project logger (dprint -> SkuDebugLog) so the capture
  lands right next to the auction.sell trace for easy time-correlation.

  Pure logging. Touches no game logic. Cheap when logging is off (a single flag
  check up front). Remove this file + its Sku.toc line once the culprit is found.

  Read-back: /skudebug log on, reproduce, /reload, then read SkuDebugLog for the
  "popup.*" lines.
]]

-- Use the project logger if present; guard for load-order safety.
local function Trace(action, payload)
   if dprint then dprint("popup." .. action, payload or {}) end
end

-- True only when the debug ring is actually recording, so the scan/format work
-- below never runs in normal play.
local function LoggingOn()
   return Sku and Sku.debug and Sku.debug.log and true or false
end

-- Substrings that mark the nags we are hunting (DBM update reminder, BugGrabber
-- throttle, generic "addon out of date / install new version"). Lowercased.
local NAG_MARKERS = {
   "zu viele fehler",            -- BugGrabber DE
   "too many errors",            -- BugGrabber EN
   "deaktiviert",                -- "...hat es sich deaktiviert"
   "deactivated",
   "veraltet",                   -- DBM "out of date"
   "out of date",
   "out-of-date",
   "neue version",               -- "lade eine neue Version herunter"
   "new version",
   "deadlybossmods",
   "aktualisier",                -- update/aktualisieren
}

local function LooksLikeNag(text)
   if type(text) ~= "string" or text == "" then return false end
   local low = text:lower()
   for i = 1, #NAG_MARKERS do
      if low:find(NAG_MARKERS[i], 1, true) then return true end
   end
   return false
end

-- ---------------------------------------------------------------------------
-- 0) SUPPRESSION (always on, NOT gated by logging).
--    Blizzard's AUCTION_HOUSE_DEPRECATED dialog ("Dieses Add-on wurde
--    deaktiviert. Neue Version installieren.") fires when Sku drives the legacy
--    auction API. It is pure noise for a screen-reader user and interrupts the
--    sell flow. We hide it the instant it shows. hooksecurefunc is a POST-hook,
--    so no taint is introduced; StaticPopup_Hide in the same call stack means
--    the dialog never reaches the screen / Sku's popup reader.
-- ---------------------------------------------------------------------------
local SUPPRESS_POPUPS = {
   ["AUCTION_HOUSE_DEPRECATED"] = true,
}
if type(StaticPopup_Show) == "function" then
   hooksecurefunc("StaticPopup_Show", function(which)
      if SUPPRESS_POPUPS[which] then
         if StaticPopup_Hide then StaticPopup_Hide(which) end
         Trace("suppressed", { which = tostring(which) })
      end
   end)
end

-- ---------------------------------------------------------------------------
-- 1) StaticPopup_Show — capture EVERY popup key + resolved text + caller stack.
--    (Catches the case where some addon does use a real StaticPopup.)
-- ---------------------------------------------------------------------------
if type(StaticPopup_Show) == "function" then
   hooksecurefunc("StaticPopup_Show", function(which, arg1, arg2)
      if not LoggingOn() then return end
      local text
      local def = StaticPopupDialogs and StaticPopupDialogs[which]
      if def and type(def.text) == "string" then
         -- def.text may contain %s placeholders; format defensively.
         local ok, formatted = pcall(string.format, def.text, tostring(arg1 or ""), tostring(arg2 or ""))
         text = ok and formatted or def.text
      end
      Trace("StaticPopup_Show", {
         which = tostring(which),
         text  = text and text:sub(1, 240) or nil,
         arg1  = arg1 ~= nil and tostring(arg1) or nil,
         isNag = LooksLikeNag(text) or LooksLikeNag(tostring(which)),
         stack = (debugstack and debugstack(2, 4, 0)) or nil,
      })
   end)
   Trace("armed", { hook = "StaticPopup_Show" })
end

-- ---------------------------------------------------------------------------
-- 2) Chat-frame AddMessage — DBM (AddMsg) and BugGrabber (print) route here.
--    We only log lines that match a nag marker, plus the caller stack so we can
--    see which addon emitted it.
-- ---------------------------------------------------------------------------
local function HookChatFrame(frame, name)
   if type(frame) ~= "table" or type(frame.AddMessage) ~= "function" then return end
   if frame.__skuPopupHooked then return end
   frame.__skuPopupHooked = true
   hooksecurefunc(frame, "AddMessage", function(_, msg)
      if not LoggingOn() then return end
      if not LooksLikeNag(msg) then return end
      Trace("chat nag", {
         frame = name,
         text  = type(msg) == "string" and msg:sub(1, 240) or tostring(msg),
         stack = (debugstack and debugstack(2, 6, 0)) or nil,
      })
   end)
end

HookChatFrame(_G.DEFAULT_CHAT_FRAME, "DEFAULT_CHAT_FRAME")
-- Also cover the other standard chat windows in case the nag is routed there.
for i = 1, (NUM_CHAT_WINDOWS or 10) do
   HookChatFrame(_G["ChatFrame" .. i], "ChatFrame" .. i)
end
Trace("armed", { hook = "chat AddMessage" })

-- ---------------------------------------------------------------------------
-- 3) Belt-and-braces: also mirror the Blizzard forbidden/blocked events into
--    SkuDebugLog (SkuErrorLog already records them, but mirroring keeps the
--    whole picture in one ring during this hunt).
-- ---------------------------------------------------------------------------
local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_ACTION_FORBIDDEN")
f:RegisterEvent("ADDON_ACTION_BLOCKED")
f:SetScript("OnEvent", function(_, event, addon, func)
   if not LoggingOn() then return end
   Trace("blizzard event", { event = event, addon = tostring(addon), func = tostring(func) })
end)

-- ---------------------------------------------------------------------------
-- 4) INTERACTION/MAIL/AH state events (Mailbox-Bug hunt).
--    The "can't sell until I open a mailbox" bug leaves no trace in any Sku-side
--    state (binding, AH-ready, owned-list are all identical fail vs success). So
--    the cure must be a WoW client INTERACTION state. Modern clients route NPC
--    frames (auctioneer, mailbox, merchant, ...) through PLAYER_INTERACTION_-
--    MANAGER_FRAME_SHOW/HIDE with a numeric type. Log those + mail/AH/lock/cursor
--    events with the interaction type so we can see exactly what the mailbox flips.
-- ---------------------------------------------------------------------------
local ix = CreateFrame("Frame")
local _ixEvents = {
   "PLAYER_INTERACTION_MANAGER_FRAME_SHOW",
   "PLAYER_INTERACTION_MANAGER_FRAME_HIDE",
   "MAIL_SHOW", "MAIL_CLOSED",
   "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED",
   "ITEM_LOCK_CHANGED",
}
for _, ev in ipairs(_ixEvents) do pcall(ix.RegisterEvent, ix, ev) end
ix:SetScript("OnEvent", function(_, event, a1, a2)
   if not LoggingOn() then return end
   Trace("ix event", { event = event, a1 = a1 ~= nil and tostring(a1) or nil,
                       a2 = a2 ~= nil and tostring(a2) or nil })
end)
