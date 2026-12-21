import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

class RidgeView extends WatchUi.WatchFace {
    private const ACCENT = 0xFFAA00;
    private const LIGHT = 0xD6DADE;
    private const GREY = 0x9CA4AD;
    private const DIM = 0x41474E;
    private const LOW = 0xFF817C;
    private const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

    private var data = new RidgeData();
    private var timeFont;
    private var sleeping = false;
    private var refreshAll = true;
    private const HEART_TIP = [[125,348], [141,348], [133,357]];

    function initialize() {
        WatchFace.initialize();
    }

    function onLayout(dc as Graphics.Dc) as Void {
        timeFont = WatchUi.loadResource(Rez.Fonts.RidgeTime) as Graphics.FontType;
    }

    function onEnterSleep() as Void {
        sleeping = true;
    }

    function onExitSleep() as Void {
        sleeping = false;
        refreshAll = true;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var clock = System.getClockTime();
        data.refresh(clock, refreshAll);
        refreshAll = false;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setAntiAlias(true);
        drawSun(dc);
        label(dc, 208, 75, Graphics.FONT_TINY, data.dateText, LIGHT);
        if (data.weatherText != "") {
            label(dc, 208, 110, Graphics.FONT_XTINY, data.weatherText, GREY);
        }

        label(dc, 204, 190, timeFont, data.timeText, Graphics.COLOR_WHITE);
        if (!sleeping) {
            var right = 204 + dc.getTextWidthInPixels(data.timeText, timeFont) / 2;
            label(dc, right + 22, 216, Graphics.FONT_TINY, clock.sec.format("%02d"), ACCENT);
        }

        drawBody(dc);
        drawSteps(dc);
        drawVitals(dc);
    }

    private function label(dc, x, y, font, text, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, text, CENTER);
    }

    private function drawSun(dc) {
        var fraction = data.daylight;
        if (fraction != null) {
            var daytime = fraction >= 0 && fraction <= 1;
            dc.setPenWidth(2);
            dc.setColor(daytime ? GREY : DIM, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(208, 208, 181, Graphics.ARC_CLOCKWISE, 150, 30);
            if (daytime) {
                var angle = (150 - 120 * fraction) * Math.PI / 180;
                dc.setColor(ACCENT, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(208 + 181 * Math.cos(angle), 208 - 181 * Math.sin(angle), 6);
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
            color = level >= 60 ? ACCENT : (level < 25 ? LOW : LIGHT);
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

    private function drawSteps(dc) {
        var fraction = data.progress;
        if (fraction != null) {
            dc.setPenWidth(3);
            dc.setColor(fraction >= 1 ? ACCENT : DIM, Graphics.COLOR_TRANSPARENT);
            dc.drawCircle(276, 289, 49);
            if (fraction > 0 && fraction < 1) {
                // Equal arc endpoints draw a complete circle, even for sub-degree progress.
                var degrees = 1 + (358 * fraction).toNumber();
                dc.setColor(LIGHT, Graphics.COLOR_TRANSPARENT);
                dc.drawArc(276, 289, 49, Graphics.ARC_CLOCKWISE, 90, (450 - degrees) % 360);
            }
        }
        label(dc, 276, 274, Graphics.FONT_XTINY, "STEPS", GREY);
        var font = dc.getTextWidthInPixels(data.stepsText, Graphics.FONT_TINY) > 82
            ? Graphics.FONT_XTINY : Graphics.FONT_TINY;
        label(dc, 276, 301, font, data.stepsText, LIGHT);
    }

    private function drawVitals(dc) {
        dc.setColor(GREY, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(129, 347, 5);
        dc.fillCircle(137, 347, 5);
        dc.fillPolygon(HEART_TIP);
        dc.setPenWidth(2);
        dc.drawRectangle(211, 344, 19, 11);
        dc.fillRectangle(232, 347, 2, 5);
        label(dc, 169, 350, Graphics.FONT_XTINY, data.heartText, GREY);
        label(dc, 267, 350, Graphics.FONT_XTINY, data.batteryText, GREY);
    }
}
