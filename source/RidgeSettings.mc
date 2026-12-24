import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Lang;
import Toybox.WatchUi;

class RidgeSettingsMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({ :title => Rez.Strings.AppName });
        // Choice indices match the values in settings.xml.
        addItem(new RidgeChoice(Rez.Strings.AccentTitle, "AccentColor", [
            Rez.Strings.Amber, Rez.Strings.Teal, Rez.Strings.Lime,
            Rez.Strings.IceBlue, Rez.Strings.Rose
        ]));
        addItem(new WatchUi.ToggleMenuItem(Rez.Strings.WeatherTitle, null,
            "ShowWeather", Properties.getValue("ShowWeather") as Boolean, null));
        addItem(new WatchUi.ToggleMenuItem(Rez.Strings.SecondsTitle, null,
            "ShowSeconds", Properties.getValue("ShowSeconds") as Boolean, null));
        addItem(new RidgeChoice(Rez.Strings.BottomTitle, "BottomLine", [
            Rez.Strings.Both, Rez.Strings.HeartOnly, Rez.Strings.BatteryOnly
        ]));
    }
}

class RidgeChoice extends WatchUi.MenuItem {
    private var labels as Array<ResourceId>;
    private var selected as Number;

    function initialize(title, key, options as Array<ResourceId>) {
        labels = options;
        var value = Properties.getValue(key);
        selected = value instanceof Number && value >= 0 && value < labels.size() ? value : 0;
        MenuItem.initialize(title, labels[selected], key, null);
    }

    function open() as Void {
        var menu = new WatchUi.Menu2({ :title => getLabel() });
        for (var i = 0; i < labels.size(); i++) {
            menu.addItem(new WatchUi.MenuItem(labels[i], null, i, null));
        }
        menu.setFocus(selected);
        WatchUi.pushView(menu, new RidgeChoiceDelegate(self), WatchUi.SLIDE_LEFT);
    }

    function selectIndex(index as Number) as Void {
        RidgeSettingsDelegate.save(self, index);
        selected = index;
        setSubLabel(labels[index]);
    }
}

class RidgeSettingsDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    static function save(item as WatchUi.MenuItem, value) as Void {
        Properties.setValue(item.getId() as String, value);
        Application.getApp().onSettingsChanged();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        if (item instanceof WatchUi.ToggleMenuItem) {
            save(item, item.isEnabled());
        } else if (item instanceof RidgeChoice) {
            item.open();
        }
    }
}

class RidgeChoiceDelegate extends WatchUi.Menu2InputDelegate {
    private var parent as RidgeChoice;

    function initialize(choice as RidgeChoice) {
        Menu2InputDelegate.initialize();
        parent = choice;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        parent.selectIndex(item.getId() as Number);
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
