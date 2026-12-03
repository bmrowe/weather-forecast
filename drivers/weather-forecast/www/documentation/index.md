<!-- Copyright 2026 Bryan Rowe. -->

# <span style="color:#4FA3D1">Simple Weather Forecast</span>

______________________________________________________________________

# <span style="color:#4FA3D1">Overview</span>

A lightweight Control4 driver that pulls the daily and current forecast for a
latitude/longitude from the free [Open-Meteo](https://open-meteo.com/) API and
exposes it as driver properties and variables for use in programming.

No account or API key is required.

______________________________________________________________________

# <span style="color:#4FA3D1">Setup</span>

1. Add the driver to the project.
1. Set **Latitude** and **Longitude** for the location you want (defaults to
   Madison, WI).
1. Choose the **Temperature Unit** (Fahrenheit or Celsius; this also switches
   wind to mph/km·h and precipitation to in/mm).
1. Optionally adjust the **Update Interval (minutes)** (15–240, default 60).

______________________________________________________________________

# <span style="color:#4FA3D1">Properties and variables</span>

The driver publishes today's high/low, "feels like" high/low, the **remaining**
overnight low (the coldest point from now until the next sunrise, taken from the
hourly series rather than the calendar-day minimum), rain chance/total/hours,
max wind and gust, UV index, weather code, sunrise/sunset, daylight minutes, and
current temperature, feels-like, wind, gust and cloud cover. Each is available
both as a read-only property and as a driver variable.

It also publishes:

| Variable                         | Type    | Meaning                                                               |
| -------------------------------- | ------- | --------------------------------------------------------------------- |
| `CURRENT_HUMIDITY`               | Number  | Relative humidity now, in %                                           |
| `CURRENT_CONDITIONS`             | String  | Current conditions as text, such as "Partly Cloudy" or "Light Rain"   |
| `CURRENT_WEATHER_CODE`           | Number  | Current WMO weather code (`WEATHER_CODE` is the day's code)           |
| `CURRENT_PRECIP`                 | Number  | Precipitation in the current interval, in inches (mm in Celsius mode) |
| `IS_RAINING`                     | Boolean | True when rain is falling now; stays false for snow                   |
| `IS_DAY`                         | Boolean | True between sunrise and sunset                                       |
| `TODAY_SNOW`                     | Number  | Today's snowfall, in inches (cm in Celsius mode)                      |
| `TOMORROW_HIGH` / `TOMORROW_LOW` | Number  | Tomorrow's high and low                                               |
| `TOMORROW_RAIN_CHANCE`           | Number  | Tomorrow's highest chance of precipitation, in %                      |

______________________________________________________________________

# <span style="color:#4FA3D1">Programming</span>

- **Events:** *Weather Updated* fires after a successful refresh; *Update
  Failed* fires on a network or API error.
- **Commands / Actions:** *Refresh Weather* (`REFRESH_WEATHER`) forces an
  immediate update.
