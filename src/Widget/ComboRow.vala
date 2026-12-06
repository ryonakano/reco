/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2018-2026 Ryo Nakano <ryonakaknock3@gmail.com>
 */

/**
 * A simple variant of [[https://valadoc.org/libadwaita-1/Adw.ComboRow.html|Adw.ComboRow]]
 * with easier integration with [[https://valadoc.org/gio-2.0/GLib.Settings.html|GLib.Settings]].
 *
 * @see Model.StringIdListItem
 *
 * Example GSchema file:
 *
 * {{{
 *   <?xml version="1.0" encoding="UTF-8"?>
 *   <schemalist>
 *     <enum id="example-id">
 *       <value value="0" nick="foo"/>
 *       <value value="1" nick="bar"/>
 *       <value value="2" nick="baz"/>
 *     </enum>
 *
 *     <schema path="/com/example/yourapp/" id="com.example.yourapp">
 *       <key name="example-key" enum="example-id">
 *         <default>'foo'</default>
 *         <summary>Example key</summary>
 *       </key>
 *     </schema>
 *   </schemalist>
 * }}}
 *
 * Example Vala code:
 *
 * {{{
 *   var list_store = new ListStore (typeof (Model.StringIdListItem));
 *   list_store.append (new Model.StringIdListItem ("foo", _("Foo")));
 *   list_store.append (new Model.StringIdListItem ("bar", _("Bar")));
 *   list_store.append (new Model.StringIdListItem ("baz", _("Baz")));
 *
 *   var comborow = new Widget.ComboRow () {
 *       title = _("Example of ComboRow"),
 *       subtitle = _("Some description."),
 *       model = list_store,
 *   };
 *
 *   var settings = new Settings ("com.example.yourapp");
 *   settings.bind ("example-key", comborow, "active-id", SettingsBindFlags.DEFAULT);
 * }}}
 */
public class Widget.ComboRow : Adw.ComboRow {
    /**
     * The value of the ID column of the active row.
     */
    public string? active_id { get; set; default = null; }

    /**
     * Display widget for the button of ComboRow.
     */
    private class ButtonWidget : Adw.Bin {
        public Gtk.Label label { get; construct; }

        construct {
            label = new Gtk.Label (null) {
                halign = Gtk.Align.START,
                ellipsize = Pango.EllipsizeMode.END,
            };

            child = label;
        }
    }

    /**
     * Display widget for the list item of ComboRow.
     */
    private class ListWidget : Gtk.Box {
        public Gtk.Label label { get; construct; }
        public Gtk.Revealer icon_revealer { get; construct; }

        construct {
            label = new Gtk.Label (null) {
                halign = Gtk.Align.START,
            };

            var selected_icon = new Gtk.Image.from_icon_name ("object-select-symbolic");

            /*
             * Use a revealer instead of changing visibility of the icon without it
             * because size for an invisible widget is not allocated in GTK,
             * causing width of the popover changes depending on the selected list item
             * differing the behavior of Adw.ComboRow with just a Gtk.StringList.
             */
            icon_revealer = new Gtk.Revealer () {
                child = selected_icon,
            };

            orientation = Gtk.Orientation.HORIZONTAL;
            append (label);
            append (icon_revealer);
        }
    }

    construct {
        var button_factory = new Gtk.SignalListItemFactory ();
        button_factory.setup.connect ((obj) => {
            var list_item = obj as Gtk.ListItem;

            var widget = new ButtonWidget ();
            list_item.child = widget;
        });
        button_factory.bind.connect ((obj) => {
            var list_item = obj as Gtk.ListItem;
            var item = list_item.item as Model.StringIdListItem;
            var widget = list_item.child as ButtonWidget;

            unowned Gtk.Label label = widget.label;
            label.label = item.display_text;
        });

        var list_factory = new Gtk.SignalListItemFactory ();
        list_factory.setup.connect ((obj) => {
            var list_item = obj as Gtk.ListItem;

            var widget = new ListWidget ();
            list_item.child = widget;
        });
        list_factory.bind.connect ((obj) => {
            var list_item = obj as Gtk.ListItem;
            var item = list_item.item as Model.StringIdListItem;
            var widget = list_item.child as ListWidget;

            unowned Gtk.Label label = widget.label;
            label.label = item.display_text;

            unowned Gtk.Revealer icon_revealer = widget.icon_revealer;
            item.bind_property ("is-selected", icon_revealer, "reveal-child",
                                BindingFlags.DEFAULT | BindingFlags.SYNC_CREATE);
        });

        this.factory = button_factory;
        this.list_factory = list_factory;

        bind_property ("selected", this, "active-id", BindingFlags.BIDIRECTIONAL,
                       selected_to_active_id, active_id_to_selected);

        notify["selected"].connect (update_combo_list_selected_icon);
    }

    private bool selected_to_active_id (Binding _, Value _selected, ref Value _active_id) {
        var pos = (uint) _selected;

        // No item is selected
        if (pos == Gtk.INVALID_LIST_POSITION) {
            _active_id.set_string (null);

            return true;
        }

        var item = (Model.StringIdListItem) model.get_item (pos);
        _active_id.set_string (item.id);

        return true;
    }

    private bool active_id_to_selected (Binding _, Value _active_id, ref Value _selected) {
        uint pos = Gtk.INVALID_LIST_POSITION;
        var id = (string) _active_id;

        ((ListStore) model).find_with_equal_func (
            // Find with id
            new Model.StringIdListItem (id, ""),
            (a, b) => {
                return (((Model.StringIdListItem) a).id == ((Model.StringIdListItem) b).id);
            },
            out pos
        );

        _selected.set_uint (pos);

        return true;
    }

    private void update_combo_list_selected_icon () {
        for (uint i = 0; i < model.get_n_items (); i++) {
            var item = (Model.StringIdListItem) model.get_object (i);
            item.is_selected = (i == selected);
        }
    }
}
