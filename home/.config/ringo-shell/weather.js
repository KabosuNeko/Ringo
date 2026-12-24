.pragma library

const ICONS = [
    { codes: [113], glyph: "\ue30d", color: "#f4c542" },
    { codes: [116, 119, 122], glyph: "\ue312", color: "#9aa0a6" },
    { codes: [176, 263, 266, 293, 296, 299, 302, 305, 308, 311, 314, 317, 320, 353, 356, 359], glyph: "\ue318", color: "#4a9de8" },
    { codes: [200, 386, 389, 392, 395], glyph: "\ue31d", color: "#e8b84a" },
    { codes: [227, 230, 323, 326, 329, 332, 335, 338, 350, 368, 371, 374, 377], glyph: "\ue31a", color: "#d8e8f4" },
    { codes: [143, 248, 260], glyph: "\ue313", color: "#8a8a8a" }
]
const CLOUDY = ICONS[1]

function icon(code) { return ICONS.find(i => i.codes.includes(Number(code))) ?? CLOUDY }

// wttr.in's j1 JSON -> what the UI shows, or null when it is not that.
function parse(text, units) {
    let data
    try { data = JSON.parse(text) } catch (e) { return null }
    const now = data?.current_condition?.[0], today = data?.weather?.[0]
    if (!now || !today) return null

    const metric = units === "metric"
    const degrees = metric ? "C" : "F"
    const sky = icon(now.weatherCode)
    const area = data.nearest_area?.[0]
    return {
        temp: Number(now["temp_" + degrees]),
        feelsLike: Number(now["FeelsLike" + degrees]),
        humidity: Number(now.humidity),
        windSpeed: Number(metric ? now.windspeedKmph : now.windspeedMiles),
        windUnit: metric ? "km/h" : "mph",
        condition: now.weatherDesc?.[0]?.value ?? "",
        iconGlyph: sky.glyph,
        iconColor: sky.color,
        sunrise: today.astronomy?.[0]?.sunrise ?? "",
        sunset: today.astronomy?.[0]?.sunset ?? "",
        latitude: Number(area?.latitude ?? 0),
        longitude: Number(area?.longitude ?? 0),
        forecast: data.weather.slice(0, 3).map(day => {
            const noon = icon(day.hourly?.[4]?.weatherCode ?? 113)
            return {
                date: day.date,
                maxTemp: Number(day["maxtemp" + degrees]),
                minTemp: Number(day["mintemp" + degrees]),
                iconGlyph: noon.glyph,
                iconColor: noon.color
            }
        })
    }
}
