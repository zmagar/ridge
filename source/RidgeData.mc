import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;

class RidgeData {
    var timeText = "";
    var dateText = "";
    var weatherText = "";
    var riseText = "--:--";
    var setText = "--:--";
    var daylight = null;
    var body = null;
    var bodyText = "--";
    var stepsText = "--";
    var progress = null;
    var heartText = "--";
    var batteryText = "--";

    private var lastMinute = null;
    private var last24Hour = null;
    private var lastTemperatureUnits = null;
    private var bodyOptions = { :period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST };
    private var lastSteps = null;
    private var lastGoal = null;
    private var lastHeart = null;
    private var liveAt = null;
    private var lastHistory = null;

    // Weather.Condition values 0 through 53, grouped into short display names.
    private const CONDITIONS = [
        "Clear", "Clouds", "Cloudy", "Rain", "Snow", "Wind",
        "Storms", "Mix", "Fog", "Haze", "Hail", "Showers",
        "Storms", "Precip", "Rain", "Rain", "Snow", "Snow",
        "Mix", "Mix", "Cloudy", "Mix", "Fair", "Fair",
        "Showers", "Showers", "Showers", "Showers?", "Storms?", "Mist",
        "Dust", "Drizzle", "Tornado", "Smoke", "Ice", "Sand",
        "Squall", "Sandstorm", "Ash", "Haze", "Fair", "Hurricane",
        "Storm", "Snow?", "Mix?", "Rain?", "Snow?", "Mix?",
        "Flurries", "Ice", "Sleet", "Mix", "Clouds", "--"
    ];

    function hhmm(hour, minute, use24) {
        if (!use24) {
            hour = (hour + 11) % 12 + 1;
        }
        return hour.format(use24 ? "%02d" : "%d") + ":" + minute.format("%02d");
    }

    function refresh(clock, force) {
        var now = Time.now();
        var stamp = now.value();
        var minute = stamp / 60;
        // Device preferences can change independently of the app settings callback.
        var settings = System.getDeviceSettings();
        if (force || minute != lastMinute || settings.is24Hour != last24Hour ||
                settings.temperatureUnits != lastTemperatureUnits) {
            lastMinute = minute;
            last24Hour = settings.is24Hour;
            lastTemperatureUnits = settings.temperatureUnits;
            var date = Gregorian.info(now, Time.FORMAT_MEDIUM);
            dateText = (date.day_of_week + " " + date.day + " " + date.month).toUpper();
            timeText = hhmm(clock.hour, clock.min, settings.is24Hour);
            var conditions = Weather.getCurrentConditions();
            weatherText = formatWeather(conditions, settings.temperatureUnits);
            readSun(conditions, now, settings.is24Hour);

            var stats = System.getSystemStats();
            var battery = stats == null ? null : stats.battery;
            batteryText = battery == null ? "--" : Math.round(battery).toNumber().toString() + "%";
        }

        readHeart(stamp, force);
    }

    // Reuse display strings until their values change.
    function refreshGauges() as Void {
        var history = SensorHistory.getBodyBatteryHistory(bodyOptions);
        var sample = history == null ? null : history.next();
        var level = sample == null ? null : sample.data;
        var nextBody = level != null && level >= 0 && level <= 100 ? level.toNumber() : null;
        if (nextBody != body) {
            body = nextBody;
            bodyText = body == null ? "--" : body.toString();
        }

        var info = ActivityMonitor.getInfo();
        var steps = info == null ? null : info.steps;
        var goal = info == null ? null : info.stepGoal;
        if (steps != lastSteps || goal != lastGoal) {
            if (steps != lastSteps) {
                stepsText = steps == null ? "--" : steps.toString();
            }
            lastSteps = steps;
            lastGoal = goal;
            progress = null;
            if (steps != null && goal != null && goal > 0) {
                progress = steps >= goal ? 1.0 : steps * 1.0 / goal;
            }
        }
    }

    private function readHeart(stamp, force) {
        var activity = Activity.getActivityInfo();
        var bpm = activity == null ? null : activity.currentHeartRate;
        if (validHeart(bpm)) {
            liveAt = stamp;
            lastHistory = null;
            if (lastHeart != bpm) {
                heartText = bpm.toString();
                lastHeart = bpm;
            }
            return;
        }
        // Keep a recent live reading, then look for newer samples once per minute.
        if (liveAt != null && stamp >= liveAt && stamp - liveAt < 60) {
            return;
        }
        var minute = stamp / 60;
        if (!force && lastHistory == minute) {
            return;
        }
        lastHistory = minute;
        var history = ActivityMonitor.getHeartRateHistory(null, true);
        if (history != null) {
            for (var sample = history.next(); sample != null; sample = history.next()) {
                if (sample.when != null && liveAt != null && sample.when.value() <= liveAt) {
                    break;
                }
                if (validHeart(sample.heartRate)) {
                    lastHeart = sample.heartRate;
                    heartText = sample.heartRate.toString();
                    return;
                }
            }
        }
        // With no newer sample, retain the last known value (initially "--").
    }

    private function validHeart(bpm) {
        return bpm != null && bpm > 0 && bpm != ActivityMonitor.INVALID_HR_SAMPLE;
    }

    private function formatWeather(conditions, units) {
        if (conditions == null) {
            return "";
        }
        var temp = conditions.temperature;
        var code = conditions.condition;
        var word = code != null && code >= 0 && code < CONDITIONS.size() ? CONDITIONS[code] : "--";
        if (temp == null) {
            return word == "--" ? "" : "-- " + word;
        }
        var fahrenheit = units == System.UNIT_STATUTE;
        if (fahrenheit) {
            temp = temp * 1.8 + 32;
        }
        return Math.round(temp).toNumber().toString() + (fahrenheit ? "°F " : "°C ") + word;
    }

    private function readSun(conditions, now, use24) {
        daylight = null;
        riseText = "--:--";
        setText = "--:--";
        var location = conditions == null ? null : conditions.observationLocationPosition;
        if (location == null) {
            return;
        }
        var rise = Weather.getSunrise(location, now);
        var setting = Weather.getSunset(location, now);
        if (rise == null || setting == null || setting.value() <= rise.value()) {
            return;
        }
        var start = Gregorian.info(rise, Time.FORMAT_SHORT);
        var end = Gregorian.info(setting, Time.FORMAT_SHORT);
        riseText = hhmm(start.hour, start.min, use24);
        setText = hhmm(end.hour, end.min, use24);
        daylight = (now.value() - rise.value()) * 1.0 / (setting.value() - rise.value());
    }
}
