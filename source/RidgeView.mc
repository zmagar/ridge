import Toybox.Application.Properties;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Timer;
import Toybox.WatchUi;

class RidgeView extends WatchUi.WatchFace {
    // Order matches the AccentColor list in settings.xml.
    private const COLORS = [0xFFAA00, 0x28DAC6, 0xBAF548, 0x86D8FF, 0xFF789D];
    private var accent;
    private var showWeather;
    private var showSeconds;
    private var bottomLine;
    private const HEART_ONLY = 1;
    private const BATTERY_ONLY = 2;
    private const LIGHT = 0xD6DADE;
    private const GREY = 0x9CA4AD;
    private const DIM = 0x41474E;
    private const LOW = 0xFF817C;
    private const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

    private var data = new RidgeData();
    private var timeFont;
    private var lightFont;
    private var protectScreen = false;
    private const SHIFT_X = [-3, 3, 3, -3];
    private const SHIFT_Y = [-4, -3, 2, 3];
    private var sleeping = false;
    private var refreshAll = true;
    private const WAKE_MS = 600;
    private var wakeTimer = new Timer.Timer();
    private var wakePending = false;
    private var wakeStart = null;
    private var sunX;
    private var sunY;
    private var stepDegrees = 0;
    private var shownMinute;
    private var shownSecond;
    private var secondsX;
    private const HEART_TIP = [[125,348], [141,348], [133,357]];
    private const CENTER_HEART_TIP = [[180,348], [196,348], [188,357]];

    function initialize() {
        WatchFace.initialize();
        loadSettings();
    }

    function loadSettings() as Void {
        var index = Properties.getValue("AccentColor");
        accent = index >= 0 && index < COLORS.size() ? COLORS[index] : COLORS[0];
        showWeather = Properties.getValue("ShowWeather");
        showSeconds = Properties.getValue("ShowSeconds");
        bottomLine = Properties.getValue("BottomLine");
        // Bypass the partial animation redraw so hidden fields are erased immediately.
        refreshAll = true;
    }

    function onLayout(dc as Graphics.Dc) as Void {
        timeFont = WatchUi.loadResource(Rez.Fonts.RidgeTime) as Graphics.FontType;
        lightFont = WatchUi.loadResource(Rez.Fonts.RidgeLight) as Graphics.FontType;
    }

    function onEnterSleep() as Void {
        stopWake();
        sleeping = true;
        protectScreen = System.getDeviceSettings().requiresBurnInProtection;
    }

    function onExitSleep() as Void {
        stopWake();
        sleeping = false;
        refreshAll = true;
        wakePending = true;
        WatchUi.requestUpdate();
    }

    function onHide() as Void {
        stopWake();
    }

    private function stopWake() {
        wakePending = false;
        if (wakeStart != null) {
            wakeTimer.stop();
            wakeStart = null;
        }
    }

    function wakeTick() as Void {
        if (wakeStart != null && !sleeping) {
            WatchUi.requestUpdate();
        }
    }

    private function hasSun() {
        return data.daylight != null && data.daylight >= 0 && data.daylight <= 1;
    }

    private function drawWakeFrame(dc, clock) {
        var elapsed = System.getTimer() - wakeStart;
        var done = elapsed >= WAKE_MS;
        var t = done ? 1.0 : elapsed * 1.0 / WAKE_MS;
        // Smoothstep uses elapsed time so delayed callbacks don't extend the motion.
        var amount = t * t * (3 - 2 * t);
        dc.setAntiAlias(true);
        if (hasSun() && data.daylight > 0) {
            // Restore just the track under the previous dot.
            dc.setClip(sunX - 8, sunY - 8, 17, 17);
            dc.setColor(GREY, Graphics.COLOR_BLACK);
            dc.clear();
            drawTrack(dc, GREY);
            dc.clearClip();
            drawDot(dc, data.daylight * amount);
        }
        if (data.progress != null && data.progress > 0) {
            extendSteps(dc, data.progress * amount);
        }
        if (showSeconds && clock.sec != shownSecond) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.fillRectangle(secondsX - 20, 195, 40, 42);
            drawSeconds(dc, clock.sec);
        }
        if (done) {
            stopWake();
        }
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var clock = System.getClockTime();
        if (sleeping && (protectScreen ||
                (System has :getDisplayMode && System.getDisplayMode() == System.DISPLAY_MODE_LOW_POWER))) {
            drawAlwaysOn(dc, clock);
            return;
        }
        if (!refreshAll && wakeStart != null && clock.min == shownMinute) {
            drawWakeFrame(dc, clock);
            return;
        }
        data.refresh(clock, refreshAll);
        refreshAll = false;
        if (wakePending) {
            wakePending = false;
            if ((hasSun() && data.daylight > 0) || (data.progress != null && data.progress > 0)) {
                wakeStart = System.getTimer();
                wakeTimer.start(method(:wakeTick), 50, true);
            }
        }
        shownMinute = clock.min;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setAntiAlias(true);
        drawSun(dc);
        label(dc, 208, 75, Graphics.FONT_TINY, data.dateText, LIGHT);
        if (showWeather && data.weatherText != "") {
            label(dc, 208, 110, Graphics.FONT_XTINY, data.weatherText, GREY);
        }

        label(dc, 204, 190, timeFont, data.timeText, Graphics.COLOR_WHITE);
        if (!sleeping && showSeconds) {
            secondsX = 226 + dc.getTextWidthInPixels(data.timeText, timeFont) / 2;
            drawSeconds(dc, clock.sec);
        }

        drawBody(dc);
        drawSteps(dc);
        drawVitals(dc);
        // A minute rollover needs fresh time and data even during the animation.
        if (wakeStart != null) {
            drawWakeFrame(dc, clock);
        }
    }

    private function drawSeconds(dc, second) {
        shownSecond = second;
        label(dc, secondsX, 216, Graphics.FONT_TINY, second.format("%02d"), accent);
    }

    // WatchFace supplies minute updates in sleep. Skip all sensor and weather reads.
    private function drawAlwaysOn(dc, clock) {
        var now = Time.now();
        var phase = (now.value() / 60) % 4;
        var x = 208 + SHIFT_X[phase];
        var y = 208 + SHIFT_Y[phase];
        var time = data.hhmm(clock.hour, clock.min, System.getDeviceSettings().is24Hour);
        var date = Gregorian.info(now, Time.FORMAT_MEDIUM);
        var shortDate = (date.day.toString() + " " + date.month).toUpper();

        dc.setAntiAlias(false);
        dc.setColor(LIGHT, Graphics.COLOR_BLACK);
        dc.clear();
        label(dc, x, y - 15, lightFont, time, LIGHT);
        label(dc, x, y + 32, Graphics.FONT_XTINY, shortDate, GREY);

        // Overlapping glyphs can survive a shift. Blank every fourth row of
        // the text region. SHIFT_Y covers all four residues modulo 4, so
        // each physical row goes black at least once every four minutes.
        dc.setPenWidth(1);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        for (var row = y - 52; row <= y + 52; row += 4) {
            dc.drawLine(x - 110, row, x + 110, row);
        }
    }

    private function label(dc, x, y, font, text, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, text, CENTER);
    }

    private function drawTrack(dc, color) {
        dc.setPenWidth(2);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(208, 208, 181, Graphics.ARC_CLOCKWISE, 150, 30);
    }

    private function drawDot(dc, fraction) {
        var angle = (150 - 120 * fraction) * Math.PI / 180;
        sunX = (208 + 181 * Math.cos(angle)).toNumber();
        sunY = (208 - 181 * Math.sin(angle)).toNumber();
        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(sunX, sunY, 6);
    }

    private function drawSun(dc) {
        if (data.daylight != null) {
            drawTrack(dc, hasSun() ? GREY : DIM);
            if (hasSun()) {
                drawDot(dc, wakeStart == null ? data.daylight : 0);
            }
        }
        label(dc, 91, 122, Graphics.FONT_XTINY, data.riseText, GREY);
        label(dc, 325, 122, Graphics.FONT_XTINY, data.setText, GREY);
    }

    private function drawBody(dc) {
        var level = data.body;
        var color = LIGHT;
        label(dc, 141, 271, Graphics.FONT_XTINY, "BODY", GREY);
        if (level != null) {
            color = level >= 60 ? accent : (level < 25 ? LOW : LIGHT);
            dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(91, 264, 6, 48);
            var height = Math.round(level * 0.48);
            if (height > 0) {
                dc.setColor(color, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(91, 312 - height, 6, height);
            }
        }
        label(dc, 141, 300, Graphics.FONT_SMALL, level == null ? "--" : level.toString(), color);
    }

    private function extendSteps(dc, fraction) {
        dc.setPenWidth(3);
        if (fraction >= 1) {
            dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
            dc.drawCircle(276, 289, 49);
        } else if (fraction > 0) {
            var degrees = 1 + (358 * fraction).toNumber();
            // Equal endpoints mean a full circle, so skip unchanged frames.
            if (degrees > stepDegrees) {
                dc.setColor(LIGHT, Graphics.COLOR_TRANSPARENT);
                dc.drawArc(276, 289, 49, Graphics.ARC_CLOCKWISE,
                    (450 - stepDegrees) % 360, (450 - degrees) % 360);
                stepDegrees = degrees;
            }
        }
    }

    private function drawSteps(dc) {
        stepDegrees = 0;
        if (data.progress != null) {
            dc.setPenWidth(3);
            dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
            dc.drawCircle(276, 289, 49);
            if (wakeStart == null) {
                extendSteps(dc, data.progress);
            }
        }
        label(dc, 276, 274, Graphics.FONT_XTINY, "STEPS", GREY);
        var font = dc.getTextWidthInPixels(data.stepsText, Graphics.FONT_TINY) > 82
            ? Graphics.FONT_XTINY : Graphics.FONT_TINY;
        label(dc, 276, 301, font, data.stepsText, LIGHT);
    }

    private function drawVitals(dc) {
        dc.setColor(GREY, Graphics.COLOR_TRANSPARENT);
        if (bottomLine != BATTERY_ONLY) {
            var heartX = bottomLine == HEART_ONLY ? 188 : 133;
            dc.fillCircle(heartX - 4, 347, 5);
            dc.fillCircle(heartX + 4, 347, 5);
            dc.fillPolygon(bottomLine == HEART_ONLY ? CENTER_HEART_TIP : HEART_TIP);
            label(dc, heartX + 36, 350, Graphics.FONT_XTINY, data.heartText, GREY);
        }
        if (bottomLine != HEART_ONLY) {
            var batteryX = bottomLine == BATTERY_ONLY ? 169 : 211;
            dc.setPenWidth(2);
            dc.drawRectangle(batteryX, 344, 19, 11);
            dc.fillRectangle(batteryX + 21, 347, 2, 5);
            label(dc, batteryX + 56, 350, Graphics.FONT_XTINY, data.batteryText, GREY);
        }
    }
}
