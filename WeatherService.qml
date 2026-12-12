pragma Singleton
import QtQuick
import Quickshell.Io

// Clima de General Fernández Oro, Río Negro, Argentina.
// Open-Meteo: API publica sin clave. Coordenadas confirmadas con Nominatim.
Item {
    id: root

    readonly property string place: "General Fernández Oro"
    property string temp: "--°"
    property string feels: "--°"
    property string humidity: "--%"
    property string wind: "-- km/h"
    property string minMax: "-- / --"
    property string condition: "Consultando..."
    property string icon: "◌"
    property var hourly: []
    property string error: ""

    readonly property string url:
        "https://api.open-meteo.com/v1/forecast"
        + "?latitude=-38.9563161&longitude=-67.9212057"
        + "&current=temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m"
        + "&daily=temperature_2m_max,temperature_2m_min"
        + "&hourly=temperature_2m,weather_code"
        + "&forecast_days=1&timezone=America%2FArgentina%2FMendoza"

    function refresh() { weatherProc.running = true }

    function glyphFor(code) {
        if (code === 0) return "☀"
        if (code === 1 || code === 2) return "◐"
        if (code === 3) return "☁"
        if (code === 45 || code === 48) return "≋"
        if (code >= 51 && code <= 67) return "☂"
        if (code >= 71 && code <= 77) return "❄"
        if (code >= 80 && code <= 82) return "☂"
        if (code === 85 || code === 86) return "❄"
        if (code >= 95) return "ϟ"
        return "◌"
    }

    function textFor(code) {
        if (code === 0) return "Despejado"
        if (code === 1 || code === 2) return "Parcialmente nublado"
        if (code === 3) return "Nublado"
        if (code === 45 || code === 48) return "Niebla"
        if (code >= 51 && code <= 67) return "Lluvia"
        if (code >= 71 && code <= 77) return "Nieve"
        if (code >= 80 && code <= 82) return "Chubascos"
        if (code === 85 || code === 86) return "Nevadas"
        if (code >= 95) return "Tormenta"
        return "Clima variable"
    }

    Process {
        id: weatherProc
        command: ["curl", "-sSL", "--max-time", "12", root.url]

        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                try {
                    const d = JSON.parse(text)
                    const c = d.current
                    root.temp = Math.round(c.temperature_2m) + "°"
                    root.feels = Math.round(c.apparent_temperature) + "°"
                    root.humidity = Math.round(c.relative_humidity_2m) + "%"
                    root.wind = Math.round(c.wind_speed_10m) + " km/h"
                    root.condition = root.textFor(c.weather_code)
                    root.icon = root.glyphFor(c.weather_code)
                    root.minMax = Math.round(d.daily.temperature_2m_min[0])
                        + "° / " + Math.round(d.daily.temperature_2m_max[0]) + "°"

                    const out = []
                    const nowHour = new Date().getHours()
                    for (var i = 0; i < d.hourly.time.length && out.length < 4; i++) {
                        const h = Number(d.hourly.time[i].slice(11, 13))
                        if (h < nowHour) continue
                        out.push({
                            hour: ("0" + h).slice(-2) + "h",
                            temp: Math.round(d.hourly.temperature_2m[i]) + "°",
                            icon: root.glyphFor(d.hourly.weather_code[i])
                        })
                    }
                    root.hourly = out
                    root.error = ""
                } catch (e) {
                    root.error = String(e)
                }
            }
        }
    }

    Timer {
        interval: 900000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Component.onCompleted: root.refresh()
}
