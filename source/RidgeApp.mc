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

    function getSettingsView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] or Null {
        return [new RidgeSettingsMenu(), new RidgeSettingsDelegate()];
    }

    function onSettingsChanged() as Void {
        if (face != null) {
            face.loadSettings();
            WatchUi.requestUpdate();
        }
    }
}
