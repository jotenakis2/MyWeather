# MyWeather

Version 1.6.0

**English** | [Français](README-fr.md)

A compact Omarchy bar widget: the current condition icon **and its temperature**
in the bar, with a popup for current conditions and a five-day forecast, and a
right-click settings menu.

MyWeather is a fork of Omarchy's built-in weather widget (`omarchy.weather`).
What it adds on top:

- the current temperature next to the condition icon in the bar
  (switch it off with `showTemperature`);
- a rounded frame around the pill, with the bar-text fill, border width and
  corner radius under the sliders of yassm's module boxes (`showFrame`,
  `frameOpacity`, `frameBorder`, `frameRadius`);
- a forecast of up to **seven days** instead of three, with a day count from
  0 to 7 and the rain probability under each day;
- a **right-click settings menu** (English and French, following the desktop
  language) for what the bar and the popup show, and to choose the place;
- a **gear button in the popup**, for the same menu;
- a **hover tooltip** on the pill with every current reading;
- a stable `User-Agent` on its HTTP requests — open-meteo's edge answers
  `403` to `curl`'s default one, which used to leave the pill without an icon
  and therefore invisible;
- a pill that stays visible when open-meteo is unreachable, by filling the
  empty icon from wttr.in.

Repository: <https://github.com/jotenakis2/MyWeather>

On the Omarchy plugin marketplace:
<https://plugins.omarchy.org/plugin.html?id=io.github.jotenakis2.myweather>.
A star on GitHub and a heart there are what help other people find it.

## Screenshots

![MyWeather in the Omarchy bar](docs/screenshots/bar.png)

![The popup with current conditions, rain probability and the settings gear](docs/screenshots/panel.png)

![The right-click settings menu](docs/screenshots/settings.png)

## Install

```bash
omarchy plugin add https://github.com/jotenakis2/MyWeather.git --enable
```

The widget lands in the bar's `centerEnd` by default. To place it explicitly:

```bash
omarchy bar move io.github.jotenakis2.myweather --section left
```

Use `left`, `centerBegin`, `center`, `centerEnd` or `right`.

To remove it:

```bash
omarchy plugin remove io.github.jotenakis2.myweather
```

## Requirements

- Omarchy with its Quickshell shell, on Hyprland
- `curl` and `jq` on `PATH`
- a Chromium-based browser (Brave, Chromium, …) for the web app the place
  click opens

The widget writes only its own entry in `~/.config/omarchy/shell.json`. It
changes the shared weather location only when you pick a place or restore the
automatic one, through `omarchy-weather-location`.

## What it shows

In the bar: the condition icon followed by the current temperature.

In the popup:

| Row | Value |
| --- | --- |
| Hero | big condition icon, current temperature, unit |
| Location | the configured place, or the one detected from your network |
| Stats | feels-like, wind, humidity, rain probability |
| Forecast | 0 to 7 days: day name, condition icon, high/low and rain probability |
| Footer | when the readings were last fetched, and a settings gear |

Hovering the bar pill shows a card with all of them at once: the place centered
on top, the readings in two columns (labels on the left edge, values on the
right edge), and the update time small and dim at the bottom right.

Clicking the location line opens that place's page on **wttr.in** as a floating
web app window (centered, reused when already open). The settings menu has a
**Location** section to pick another city (Open-Meteo geocoding) or go back to
the automatic location detected by `geo.omarchy.org` (the default).

## Clicks

| Button | Action |
| --- | --- |
| Left | open or close the popup |
| Right | open the settings menu |
| Middle | refresh now |
| Gear (in the popup) | open the settings menu |

The menu can also be opened from a keybinding or a script:

```bash
omarchy-shell omarchy.weather settings
```

## Settings

Right-clicking the pill (or the gear in the popup) opens the settings menu. It
follows the desktop language (English and French catalogs ship with the plugin)
and is laid out in three sections:

1. **Location**: automatic detection (default), or a city from the search;
2. **Bar settings**: temperature and condition icon in the pill, and the
   rounded frame around it (fill, border and corner radius);
3. **Panel settings**: the popup's readings and the forecast day count.

Bar and panel values are written straight into this widget's entry in
`~/.config/omarchy/shell.json`:

| Key | Default | Meaning |
| --- | --- | --- |
| `showTemperature` | `true` | temperature next to the icon in the bar |
| `showIcon` | `true` | condition icon in the bar |
| `showFrame` | `true` | rounded frame around the bar pill |
| `frameOpacity` | `3` | frame fill, percentage of the bar foreground (0 to 30) |
| `frameBorder` | theme width | frame border width in pixels, 1 to 4 |
| `frameRadius` | `4` | frame corner radius in pixels, 0 to 12 (0 for square corners) |
| `showFeelsLike` | `true` | feels-like value in the popup |
| `showWind` | `true` | wind speed in the popup |
| `showHumidity` | `true` | humidity in the popup |
| `showRain` | `true` | rain probability in the popup |
| `showLocation` | `true` | place name in the popup |
| `showUpdatedAt` | `true` | last-update footer in the popup |
| `forecastDays` | `5` | days in the forecast row, 0 to 7 (0 hides it); panel setting |
| `unit` | `""` | `""` automatic (country, then locale), or `metric` / `imperial` |
| `refreshMinutes` | `15` | refresh interval in minutes (minimum 1) |

The bar pill always keeps at least the icon or the temperature: the menu
refuses to switch off the last one.

The same values can be set from the command line:

```bash
omarchy bar set io.github.jotenakis2.myweather showTemperature false --json
omarchy bar set io.github.jotenakis2.myweather forecastDays 2 --json
```

## Where the data comes from

- `wttr.in` for the current conditions and the popup's fallback forecast
  (its `chanceofrain` fills the same rain lines);
- `api.open-meteo.com` for the fast current reading, the daily forecast, the
  current rain probability (`current=precipitation_probability`) and each
  day's (`precipitation_probability_max`);
- `geo.omarchy.org` to detect the location when none is configured;
- `geocoding-api.open-meteo.com` for the location search.

The configured location is kept in
`~/.local/state/omarchy/settings/weather.json` by `omarchy-weather-location`;
the widget only reads that file and lets the CLI write it. No telemetry, no
background process: requests are made by the widget itself on open and on the
refresh timer.

## License

MIT. The widget is a fork of Omarchy's weather plugin
(© David Heinemeier Hansson); the modifications are © 2026 Jotenakis.
See [LICENSE](LICENSE).
