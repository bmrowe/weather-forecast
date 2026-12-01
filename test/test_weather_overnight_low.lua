-- Overnight "remaining low" calculation in the weather-forecast driver.
--
-- Drives the real CheckResponse through the C4 shim with crafted hourly data
-- and asserts the overnight minimum is taken from the hourly series (within the
-- window from "now" to the next sunrise, plus an hour of margin), not the
-- calendar-day minimum. This is the path fixed in "Fix overnight low
-- calculation" (release v5).

local T = require("testlib")

-- Load the driver entry point by a path relative to this test file, so it works
-- whether `make test` runs from the project root or run_test.sh runs from test/.
local here = debug.getinfo(1, "S").source:sub(2)
local dir = here:match("^(.*)[/\\][^/\\]*$") or "."
assert(loadfile(dir .. "/../drivers/weather-forecast/driver.lua"))()

-- Capture what the driver writes.
local vars = {}
local events = {}
function C4:SetVariable(name, value)
  vars[name] = value
end
function C4:UpdateProperty(_, _) end
function C4:FireEvent(name)
  events[#events + 1] = name
end

Properties = { ["Temperature Unit"] = "Fahrenheit", ["Debug Mode"] = "Off" }

-- The driver's dedupe guard requires context.requestId == g_RequestId.
g_RequestId = 1

local function run(data)
  vars = {}
  events = {}
  g_LastProps = {}
  g_LastVars = {}
  CheckResponse(nil, 200, {}, data, { requestId = g_RequestId, isRetry = false }, "http://test")
end

-- Daily low is 50/48, but the hourly series dips to 41/38 before dawn, so the
-- "remaining" overnight low should be 41/38.
local function fixture()
  return {
    current = {
      time = "2026-11-30T22:00",
      temperature_2m = 54,
      apparent_temperature = 52,
      wind_speed_10m = 5,
      wind_gusts_10m = 9,
      cloud_cover = 20,
    },
    daily = {
      temperature_2m_max = { 60 },
      temperature_2m_min = { 50 },
      apparent_temperature_max = { 58 },
      apparent_temperature_min = { 48 },
      sunrise = { "2026-11-30T07:00", "2026-12-01T07:00" },
      sunset = { "2026-11-30T16:30" },
    },
    hourly = {
      time = {
        "2026-11-30T22:00",
        "2026-11-30T23:00",
        "2026-12-01T00:00",
        "2026-12-01T01:00",
        "2026-12-01T02:00",
        "2026-12-01T03:00",
        "2026-12-01T04:00",
        "2026-12-01T05:00",
        "2026-12-01T06:00",
        "2026-12-01T07:00",
        "2026-12-01T08:00",
      },
      temperature_2m = { 55, 53, 50, 48, 46, 44, 43, 42, 41, 43, 45 },
      apparent_temperature = { 52, 50, 47, 45, 43, 41, 40, 39, 38, 40, 42 },
    },
  }
end

T.section("Overnight low comes from the hourly series, not the daily min")
run(fixture())
T.eq("daily low preserved (TODAY_LOW)", vars.TODAY_LOW, 50)
T.eq("daily feels low preserved (FEELS_LIKE_LOW)", vars.FEELS_LIKE_LOW, 48)
T.eq("overnight low is the hourly min (REMAINING_LOW)", vars.REMAINING_LOW, 41)
T.eq("overnight feels-like low is the hourly min", vars.REMAINING_FEELS_LIKE_LOW, 38)
T.eq("success event fired", events[1], "Weather Updated")

T.section("With no upcoming sunrise, falls back to the daily low")
local past = fixture()
past.daily.sunrise = { "2026-11-29T07:00", "2026-11-30T07:00" } -- all before "now"
run(past)
T.eq("REMAINING_LOW falls back to daily low", vars.REMAINING_LOW, 50)
T.eq("REMAINING_FEELS_LIKE_LOW falls back to daily feels low", vars.REMAINING_FEELS_LIKE_LOW, 48)

T.finish()
