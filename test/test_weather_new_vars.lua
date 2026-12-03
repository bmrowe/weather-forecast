-- Variables added for current humidity/conditions/precipitation, IS_RAINING,
-- IS_DAY, today's snowfall and tomorrow's forecast.

local T = require("testlib")

local here = debug.getinfo(1, "S").source:sub(2)
local dir = here:match("^(.*)[/\\][^/\\]*$") or "."
assert(loadfile(dir .. "/../drivers/weather-forecast/driver.lua"))()

local vars = {}
local props = {}
function C4:SetVariable(name, value)
  vars[name] = value
end
function C4:UpdateProperty(name, value)
  props[name] = value
end
function C4:FireEvent(_) end

Properties = { ["Temperature Unit"] = "Fahrenheit", ["Debug Mode"] = "Off" }
g_RequestId = 1

local function run(data)
  vars, props = {}, {}
  g_LastProps, g_LastVars = {}, {}
  CheckResponse(nil, 200, {}, data, { requestId = g_RequestId, isRetry = false }, "http://test")
end

local function fixture()
  return {
    current = {
      time = "2026-12-02T14:00",
      temperature_2m = 40,
      apparent_temperature = 35,
      relative_humidity_2m = 81.6,
      weather_code = 61,
      precipitation = 0.02,
      rain = 0.02,
      showers = 0,
      is_day = 1,
    },
    daily = {
      temperature_2m_max = { 42, 38.6 },
      temperature_2m_min = { 30, 25.4 },
      apparent_temperature_max = { 40, 36 },
      apparent_temperature_min = { 25, 20 },
      precipitation_probability_max = { 90, 40 },
      snowfall_sum = { 1.5, 0 },
      sunrise = { "2026-12-02T07:10", "2026-12-03T07:11" },
      sunset = { "2026-12-02T16:25", "2026-12-03T16:25" },
    },
  }
end

T.section("Current values and tomorrow's forecast are published")
run(fixture())
T.eq("CURRENT_HUMIDITY rounded", vars.CURRENT_HUMIDITY, 82)
T.eq("CURRENT_WEATHER_CODE", vars.CURRENT_WEATHER_CODE, 61)
T.eq("CURRENT_CONDITIONS text", vars.CURRENT_CONDITIONS, "Light Rain")
T.eq("CURRENT_PRECIP", vars.CURRENT_PRECIP, 0.02)
T.eq("IS_RAINING true", vars.IS_RAINING, "1")
T.eq("IS_DAY true", vars.IS_DAY, "1")
T.eq("TODAY_SNOW", vars.TODAY_SNOW, 1.5)
T.eq("TOMORROW_HIGH rounded", vars.TOMORROW_HIGH, 39)
T.eq("TOMORROW_LOW rounded", vars.TOMORROW_LOW, 25)
T.eq("TOMORROW_RAIN_CHANCE", vars.TOMORROW_RAIN_CHANCE, 40)
T.eq("Raining Now property", props["Raining Now:"], "Yes")
T.eq("Snow Total property", props["Snow Total:"], "1.5 in")

T.section("Snow at night is not rain")
local snow = fixture()
snow.current.weather_code = 73
snow.current.rain = 0
snow.current.is_day = 0
run(snow)
T.eq("IS_RAINING false during snow", vars.IS_RAINING, "0")
T.eq("IS_DAY false at night", vars.IS_DAY, "0")
T.eq("CURRENT_CONDITIONS snow", vars.CURRENT_CONDITIONS, "Snow")

T.section("Missing fields are not written as fake values")
local partial = fixture()
partial.current = { time = "2026-12-02T14:00", temperature_2m = 40 }
partial.daily.temperature_2m_max = { 42 }
partial.daily.temperature_2m_min = { 30 }
partial.daily.precipitation_probability_max = { 90 }
run(partial)
T.eq("IS_DAY not written", vars.IS_DAY, nil)
T.eq("IS_RAINING not written", vars.IS_RAINING, nil)
T.eq("CURRENT_HUMIDITY not written", vars.CURRENT_HUMIDITY, nil)
T.eq("TOMORROW_HIGH not written", vars.TOMORROW_HIGH, nil)
T.eq("TODAY_HIGH still written", vars.TODAY_HIGH, 42)

T.finish()
