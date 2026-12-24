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
    private const LOW = 0xEF2020;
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
    private const EDGE_RADIUS = 196;
    // Mirrored sweeps from the bottom toward the sides of the dial.
    private const BODY_START = 248;
    private const STEPS_START = 292;
    private const SWEEP = 64;
    private var secondsX;
    private const SECONDS_Y = 235;
    private var wakeTimer = new Timer.Timer();
    private var wakePending = false;
    private var wakeStart = null;
    private var lastGaugeReadMs = null;
    private var sunX;
    private var sunY;
    private var bodyDegrees = 0;
    private var stepDegrees = 0;
    private var shownMinute;
    private var shownSecond;
    private const HEART_TIP = [[131,362], [147,362], [139,371]];
    private const CENTER_HEART_TIP = [[180,362], [196,362], [188,371]];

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
        extendGauges(dc, amount);
        if (showSeconds && clock.sec != shownSecond) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.fillRectangle(secondsX - 17, SECONDS_Y - 16, 34, 32);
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
        // Keep the wake snapshot even if a minute rollover forces a full redraw.
        if (!sleeping && wakeStart == null) {
            var nowMs = System.getTimer();
            if (wakePending || lastGaugeReadMs == null || nowMs - lastGaugeReadMs >= 1000) {
                data.refreshGauges();
                lastGaugeReadMs = nowMs;
            }
        }
        data.refresh(clock, refreshAll);
        refreshAll = false;
        if (wakePending) {
            wakePending = false;
            if ((hasSun() && data.daylight > 0) || (data.progress != null && data.progress > 0) ||
                    (data.body != null && data.body > 0)) {
                wakeStart = System.getTimer();
                wakeTimer.start(method(:wakeTick), 50, true);
            }
        }
        shownMinute = clock.min;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setAntiAlias(true);
        drawSun(dc);
        label(dc, 208, 58, Graphics.FONT_SMALL, data.dateText, LIGHT);
        if (showWeather && data.weatherText != "") {
            label(dc, 208, 94, Graphics.FONT_XTINY, data.weatherText, GREY);
        }

        var withSeconds = !sleeping && showSeconds;
        var timeX = withSeconds ? 192 : 208;
        label(dc, timeX, 190, timeFont, data.timeText, Graphics.COLOR_WHITE);
        if (withSeconds) {
            secondsX = timeX + dc.getTextWidthInPixels(data.timeText, timeFont) / 2 + 20;
            drawSeconds(dc, clock.sec);
        }

        drawGauges(dc);
        drawVitals(dc);
        // A minute rollover needs fresh time and data even during the animation.
        if (wakeStart != null) {
            drawWakeFrame(dc, clock);
        }
    }

    private function drawSeconds(dc, second) {
        shownSecond = second;
        label(dc, secondsX, SECONDS_Y, Graphics.FONT_TINY, second.format("%02d"), accent);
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
        label(dc, x, y - 24, lightFont, time, LIGHT);
        label(dc, x, y + 67, Graphics.FONT_SMALL, shortDate, GREY);

        // Overlapping glyphs can survive a shift. Blank every fourth row of
        // the text region. SHIFT_Y covers all four residues modulo 4, so
        // each physical row goes black at least once every four minutes.
        dc.setPenWidth(1);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        for (var row = y - 96; row <= y + 96; row += 4) {
            dc.drawLine(x - 174, row, x + 174, row);
        }
    }

    private function label(dc, x, y, font, text, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, text, CENTER);
    }

    private function drawTrack(dc, color) {
        dc.setPenWidth(2);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(208, 208, EDGE_RADIUS, Graphics.ARC_CLOCKWISE, 150, 30);
    }

    private function drawDot(dc, fraction) {
        var angle = (150 - 120 * fraction) * Math.PI / 180;
        sunX = (208 + EDGE_RADIUS * Math.cos(angle)).toNumber();
        sunY = (208 - EDGE_RADIUS * Math.sin(angle)).toNumber();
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
        label(dc, 87, 112, Graphics.FONT_XTINY, data.riseText, GREY);
        label(dc, 329, 112, Graphics.FONT_XTINY, data.setText, GREY);
    }

    private function bodyColor() {
        if (data.body == null) {
            return LIGHT;
        }
        return data.body >= 60 ? accent : (data.body < 25 ? LOW : LIGHT);
    }

    // Equal endpoints draw a full circle. Reserve the final degree for a full gauge.
    private function gaugeDegrees(fraction) {
        if (fraction <= 0) {
            return 0;
        }
        return fraction >= 1 ? SWEEP : 1 + ((SWEEP - 2) * fraction).toNumber();
    }

    private function extendGauges(dc, amount) {
        dc.setPenWidth(5);
        if (data.body != null) {
            var left = gaugeDegrees(data.body * amount / 100.0);
            if (left > bodyDegrees) {
                dc.setColor(bodyColor(), Graphics.COLOR_TRANSPARENT);
                dc.drawArc(208, 208, EDGE_RADIUS, Graphics.ARC_CLOCKWISE,
                    BODY_START - bodyDegrees, BODY_START - left);
                bodyDegrees = left;
            }
        }
        if (data.progress != null) {
            var right = gaugeDegrees(data.progress * amount);
            if (right > stepDegrees) {
                dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
                dc.drawArc(208, 208, EDGE_RADIUS, Graphics.ARC_COUNTER_CLOCKWISE,
                    STEPS_START + stepDegrees, STEPS_START + right);
                stepDegrees = right;
            }
        }
    }

    private function drawGauges(dc) {
        bodyDegrees = 0;
        stepDegrees = 0;
        dc.setPenWidth(3);
        dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
        if (data.body != null) {
            dc.drawArc(208, 208, EDGE_RADIUS, Graphics.ARC_CLOCKWISE,
                BODY_START, BODY_START - SWEEP);
        }
        if (data.progress != null) {
            dc.drawArc(208, 208, EDGE_RADIUS, Graphics.ARC_COUNTER_CLOCKWISE,
                STEPS_START, STEPS_START + SWEEP);
        }
        if (wakeStart == null) {
            extendGauges(dc, 1.0);
        }
        label(dc, 112, 282, Graphics.FONT_XTINY, "BODY", GREY);
        label(dc, 304, 282, Graphics.FONT_XTINY, "STEPS", GREY);
        label(dc, 112, 314, Graphics.FONT_MEDIUM, data.bodyText, bodyColor());

        // Keep the right edge inside the text inset even for six-digit totals.
        var font = Graphics.FONT_MEDIUM;
        if (dc.getTextWidthInPixels(data.stepsText, font) > 82) {
            font = Graphics.FONT_TINY;
        }
        if (dc.getTextWidthInPixels(data.stepsText, font) > 82) {
            font = Graphics.FONT_XTINY;
        }
        label(dc, 304, 314, font, data.stepsText, LIGHT);
    }

    private function drawVitals(dc) {
        dc.setColor(GREY, Graphics.COLOR_TRANSPARENT);
        if (bottomLine != BATTERY_ONLY) {
            var heartX = bottomLine == HEART_ONLY ? 188 : 139;
            dc.fillCircle(heartX - 4, 361, 5);
            dc.fillCircle(heartX + 4, 361, 5);
            dc.fillPolygon(bottomLine == HEART_ONLY ? CENTER_HEART_TIP : HEART_TIP);
            label(dc, heartX + 36, 364, Graphics.FONT_XTINY, data.heartText, GREY);
        }
        if (bottomLine != HEART_ONLY) {
            var batteryX = bottomLine == BATTERY_ONLY ? 169 : 208;
            dc.setPenWidth(2);
            dc.drawRectangle(batteryX, 358, 19, 11);
            dc.fillRectangle(batteryX + 21, 361, 2, 5);
            label(dc, batteryX + 56, 364, Graphics.FONT_XTINY, data.batteryText, GREY);
        }
    }
}
