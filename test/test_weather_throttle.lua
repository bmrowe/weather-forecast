-- The request-id guard that keeps stale or duplicated API responses from being
-- applied (and from firing spurious variable-change events), and the fetch /
-- retry request-id accounting. This is the "error handling, reducing excessive
-- calls to API" behaviour.

local T = require("testlib")

local here = debug.getinfo(1, "S").source:sub(2)
local dir = here:match("^(.*)[/\\][^/\\]*$") or "."
assert(loadfile(dir .. "/../drivers/weather-forecast/driver.lua"))()

local vars = {}
local events = {}
function C4:SetVariable(name, value)
  vars[name] = value
end
function C4:UpdateProperty(_, _) end
function C4:FireEvent(name)
  events[#events + 1] = name
end

Properties = {
  ["Temperature Unit"] = "Fahrenheit",
  ["Debug Mode"] = "Off",
  ["Latitude"] = "43.0699",
  ["Longitude"] = "-89.4126",
}

local function validData()
  return {
    current = { time = "2026-11-30T22:00", temperature_2m = 54, apparent_temperature = 52 },
    daily = {
      temperature_2m_max = { 60 },
      temperature_2m_min = { 50 },
      apparent_temperature_max = { 58 },
      apparent_temperature_min = { 48 },
      sunrise = { "2026-12-01T07:00" },
      sunset = { "2026-11-30T16:30" },
    },
  }
end

T.section("A stale response (an old request id) is ignored")
vars, events = {}, {}
g_LastVars = {}
g_RequestId = 2
CheckResponse(nil, 200, {}, validData(), { requestId = 1, isRetry = false }, "http://test")
T.eq("no variables written for a stale response", next(vars), nil)
T.eq("no event fired for a stale response", #events, 0)

T.section("The current response (matching request id) is applied")
vars, events = {}, {}
g_LastVars = {}
CheckResponse(nil, 200, {}, validData(), { requestId = 2, isRetry = false }, "http://test")
T.eq("TODAY_LOW written", vars.TODAY_LOW, 50)
T.eq("Weather Updated fired", events[1], "Weather Updated")

T.section("FetchWeather bumps the request id; a retry reuses it")
-- Stub the network call so no HTTP happens; capture the context it would send.
local sent = {}
urlGet = function(_url, _headers, _cb, context, _opts)
  sent[#sent + 1] = context
end
g_RequestId = 0
FetchWeather() -- a fresh fetch: id -> 1
T.eq("request id incremented on a fresh fetch", g_RequestId, 1)
T.eq("fetch carried the current id", sent[1].requestId, 1)
T.eq("fetch marked not-a-retry", sent[1].isRetry, false)
FetchWeather(true) -- a retry: id stays 1
T.eq("retry does not bump the request id", g_RequestId, 1)
T.eq("retry carried the same id", sent[2].requestId, 1)

T.finish()
