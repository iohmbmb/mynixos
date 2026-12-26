pragma Singleton
import QtQuick
import Quickshell

// Open-Meteo: free, and needs no account.
Singleton {
    id: root

    property bool ready: false
    property string temperature: "--°"
    property string icon: "cloud"
    property string sky: "Not loaded yet"
    property string feels: ""
    property int rain: 0
    property int wind: 0
    property var hours: []     // { label, icon, value }
    property var days: []      // { label, icon, low, high }

    function signed(v) { const n = Math.round(v); return (n > 0 ? "+" : "") + n + "°"; }
    function pick(code, day) {
        if (code <= 1) return day ? "light" : "moon";
        if (code <= 48) return "cloud";
        if ((code >= 71 && code <= 77) || code === 85 || code === 86) return "snow";
        return "rain";
    }
    function describe(code) {
        if (code === 0) return "Clear";
        if (code <= 2) return "Partly cloudy";
        if (code === 3) return "Cloudy";
        if (code <= 48) return "Fog";
        if (code <= 57) return "Drizzle";
        if (code <= 67) return "Rain";
        if (code <= 77) return "Snow";
        if (code <= 82) return "Showers";
        if (code <= 86) return "Snow showers";
        return "Thunderstorm";
    }
    function hourLabel(iso) {
        const h = Number(iso.slice(11, 13));
        return Config.clock24 ? iso.slice(11, 16) : (h % 12 || 12) + (h < 12 ? " AM" : " PM");
    }

    function load() {
        const request = new XMLHttpRequest();
        request.onreadystatechange = () => {
            if (request.readyState !== XMLHttpRequest.DONE)
                return;
            try {
                if (request.status !== 200)
                    throw new Error("HTTP " + request.status);
                const d = JSON.parse(request.responseText);
                const c = d.current;
                temperature = signed(c.temperature_2m) + "C";
                feels = signed(c.apparent_temperature) + "C";
                icon = pick(c.weather_code, c.is_day === 1);
                sky = describe(c.weather_code);
                wind = Math.round(c.wind_speed_10m);
                rain = d.hourly.precipitation_probability[0] ?? 0;
                hours = d.hourly.time.map((t, i) => ({
                    label: hourLabel(t),
                    icon: pick(d.hourly.weather_code[i], d.hourly.is_day[i] === 1),
                    value: signed(d.hourly.temperature_2m[i])
                }));
                days = d.daily.time.slice(1).map((t, i) => ({
                    label: new Date(t + "T12:00").toLocaleDateString(Qt.locale("en_GB"), "dddd"),
                    icon: pick(d.daily.weather_code[i + 1], true),
                    low: d.daily.temperature_2m_min[i + 1],
                    high: d.daily.temperature_2m_max[i + 1]
                }));
                ready = true;
                again.interval = 15 * 60 * 1000;
            } catch (error) {
                console.warn("Weather:", error);
                again.interval = 60 * 1000;
            }
            again.restart();
        };
        request.open("GET", "https://api.open-meteo.com/v1/forecast?latitude=" + Config.latitude + "&longitude=" + Config.longitude
            + "&current=temperature_2m,apparent_temperature,weather_code,is_day,wind_speed_10m"
            + "&hourly=temperature_2m,weather_code,is_day,precipitation_probability&forecast_hours=6"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min&forecast_days=5&timezone=auto");
        request.send();
    }

    Timer {
        id: again
        interval: 60000
        onTriggered: root.load()
    }
    // Another place, or another way to write the hours
    readonly property string about: Config.latitude + " " + Config.longitude + " " + Config.clock24
    onAboutChanged: {
        again.interval = 500;
        again.restart();
    }
    Component.onCompleted: load()
}
