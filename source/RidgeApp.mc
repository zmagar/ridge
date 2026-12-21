import Toybox.Application;
import Toybox.WatchUi;

class RidgeApp extends Application.AppBase {
    private var face;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        face = new RidgeView();
        return [face];
    }

    function onSettingsChanged() as Void {
        if (face != null) {
            face.loadSettings();
            WatchUi.requestUpdate();
        }
    }
}
