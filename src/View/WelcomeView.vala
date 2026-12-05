/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2018-2026 Ryo Nakano <ryonakaknock3@gmail.com>
 */

public class View.WelcomeView : AbstractView {
    public signal void start_recording (uint delay_sec);

    ///TRANSLATORS: This is the label of a button that shows a file dialog to select a folder
    // where the app saves recodings automatically
    private const string DESTINATION_CHOOSER_DEFAULT_LABEL = N_("Destination…");

    private unowned Manager.DeviceManager device_manager;

    private Gtk.Switch autosave_switch;
    private Widget.FolderChooserButton destination_chooser_button;
    private Adw.ExpanderRow autosave_expanderrow;
    private Gtk.Button record_button;

    private Ryokucha.DropDownText source_combobox;
    private Gtk.DropDown mic_combobox;

    public WelcomeView () {
    }

    construct {
        device_manager = Manager.DeviceManager.get_default ();

        /*************************************************/
        /* Source                                        */
        /*************************************************/
        // TODO: Does this work?
        var source_list = new Gtk.StringList ({
            _("Microphone"),
            _("System"),
            _("Both"),
        });

        var source_comborow = new Adw.ComboRow () {
            title = _("Record From"),
            model = source_list,
        };

        var mic_comborow_factory = new Gtk.SignalListItemFactory ();
        mic_comborow_factory.bind.connect (mic_comborow_factory_bind);
        mic_comborow_factory.setup.connect (mic_comborow_factory_setup);

        var mic_comborow = new Adw.ComboRow () {
            title = _("Microphone"),
            model = device_manager.sources_list,
            factory = mic_comborow_factory,
        };

        var mono_toggle = new Adw.Toggle () {
            name = "mono",
            label = _("Mono"),
        };
        var stereo_toggle = new Adw.Toggle () {
            name = "stereo",
            label = _("Stereo"),
        };
        var chan_toggles = new Adw.ToggleGroup () {
            valign = Gtk.Align.CENTER,
        };
        chan_toggles.add (mono_toggle);
        chan_toggles.add (stereo_toggle);

        var chan_togglerow = new Adw.ActionRow () {
            title = _("Channels"),
        };
        chan_togglerow.add_suffix (chan_toggles);

        var source_group = new Adw.PreferencesGroup () {
            title = _("Source"),
        };
        source_group.add (source_comborow);
        source_group.add (mic_comborow);
        source_group.add (chan_togglerow);

        /*************************************************/
        /* Timer                                         */
        /*************************************************/
        var delay_spinrow = new Adw.SpinRow.with_range (0, 15, 1) {
            title = _("Delay in Seconds"),
        };

        var length_spinrow = new Adw.SpinRow.with_range (0, 600, 1) {
            title = _("Length in Seconds"),
        };

        var timer_group = new Adw.PreferencesGroup () {
            title = _("Timer"),
        };
        timer_group.add (delay_spinrow);
        timer_group.add (length_spinrow);

        /*************************************************/
        /* Saving                                        */
        /*************************************************/
        // TODO: Does this work?
        var format_list = new Gtk.StringList ({
            _("ALAC"),
            _("FLAC"),
            _("MP3"),
            _("Ogg Vorbis"),
            _("Opus"),
            _("WAV"),
        });

        var format_comborow = new Adw.ComboRow () {
            title = _("Format"),
            model = format_list,
        };

        var metadata_switchrow = new Adw.SwitchRow () {
            title = _("Add Metadata"),
            subtitle = _("Add record year and your real name in recording files"),
        };

        autosave_switch = new Gtk.Switch () {
            valign = Gtk.Align.CENTER,
            active = false,
        };

        destination_chooser_button = new Widget.FolderChooserButton (
            _(DESTINATION_CHOOSER_DEFAULT_LABEL),
            _("Select Autosave Destination")
        ) {
            valign = Gtk.Align.CENTER,
            tooltip_text = _("Select Autosave Destination")
        };

        string autosave_path = Application.settings.get_string ("autosave-destination");
        if (!FileUtils.test (autosave_path, FileTest.IS_DIR)) {
            // Clear no longer exists or invalid path and disable autosave
            Application.settings.reset ("autosave-destination");
        } else {
            autosave_switch.active = true;
            destination_chooser_button.label = Path.get_basename (autosave_path);
        }

        var autosave_dest_row = new Adw.ActionRow () {
            title = _("Destination"),
            activatable_widget = destination_chooser_button,
        };
        autosave_dest_row.add_suffix (destination_chooser_button);

        autosave_expanderrow = new Adw.ExpanderRow () {
            title = _("Autosave"),
        };
        autosave_expanderrow.add_suffix (autosave_switch);
        autosave_expanderrow.add_row (autosave_dest_row);

        var saving_group = new Adw.PreferencesGroup () {
            title = _("Saving"),
        };
        saving_group.add (format_comborow);
        saving_group.add (metadata_switchrow);
        saving_group.add (autosave_expanderrow);

        var content_area = new Gtk.Box (Gtk.Orientation.VERTICAL, 6) {
            vexpand = true,
            margin_top = 6,
            margin_bottom = 6,
            margin_start = 6,
            margin_end = 6,
        };
        content_area.append (source_group);
        content_area.append (timer_group);
        content_area.append (saving_group);

        var content_scrolled = new Gtk.ScrolledWindow () {
            child = content_area,
        };

        record_button = new Gtk.Button () {
            icon_name = "audio-input-microphone-symbolic",
            tooltip_text = _("Start Recording"),
            halign = Gtk.Align.CENTER,
            margin_top = 12,
            width_request = 48,
            height_request = 48
        };
        record_button.add_css_class ("record-button");
        ((Gtk.Image) record_button.child).icon_size = Gtk.IconSize.LARGE;

        var control_bar = new Widget.ControlBar ();
        control_bar.append (record_button);

        var toolbar_view = new Adw.ToolbarView ();
        toolbar_view.set_content (content_scrolled);
        toolbar_view.add_bottom_bar (control_bar);

        append (toolbar_view);

        Application.settings.bind ("delay", delay_spinrow, "value", SettingsBindFlags.DEFAULT);
        Application.settings.bind ("length", length_spinrow, "value", SettingsBindFlags.DEFAULT);
        Application.settings.bind ("add-metadata", metadata_switchrow, "active", SettingsBindFlags.DEFAULT);

        // Make mic_comborow insensitive if selected source is system and sensitive otherwise
        source_comborow.bind_property ("selected", mic_comborow, "sensitive",
            BindingFlags.DEFAULT | BindingFlags.SYNC_CREATE,
            (binding, from_value, ref to_value) => {
                var selected = (uint) from_value;
                to_value.set_boolean (selected != Define.SourceID.SYSTEM);
                return true;
            }
        );

#if 0
        Application.settings.bind ("source", source_combobox, "active-id", SettingsBindFlags.DEFAULT);
        Application.settings.bind ("format", format_combobox, "active-id", SettingsBindFlags.DEFAULT);
        Application.settings.bind ("channel", channels_combobox, "active-id", SettingsBindFlags.DEFAULT);
        device_manager.bind_property ("default_source_pos", mic_combobox, "selected", BindingFlags.SYNC_CREATE);
        // TODO: Specify selected microphone not via DeviceManager which shouldn't know anything about UI
        mic_combobox.bind_property ("selected", device_manager, "selected_source_pos", BindingFlags.SYNC_CREATE);

        var event_controller = new Gtk.EventControllerKey ();
        event_controller.key_pressed.connect ((keyval, keycode, state) => {
            if (Gdk.ModifierType.CONTROL_MASK in state) {
                switch (keyval) {
                    case Gdk.Key.R:
                        if (Gdk.ModifierType.SHIFT_MASK in state) {
                            // Only start recording when recording source is connected
                            bool is_connected = get_is_source_connected ();
                            if (is_connected) {
                                start_recording ((uint) delay_spinrow.value);
                            }

                            return Gdk.EVENT_STOP;
                        }

                        break;
                    default:
                        break;
                }
            }

            return Gdk.EVENT_PROPAGATE;
        });
        ((Gtk.Widget) this).add_controller (event_controller);

        source_combobox.changed.connect (() => {
            record_button.sensitive = get_is_source_connected ();
        });
#endif

        autosave_switch.notify["active"].connect (toggle_autosave);

        destination_chooser_button.folder_set.connect (remember_autosave_dir);

        record_button.clicked.connect (() => {
            start_recording ((uint) delay_spinrow.value);
        });

#if 0
        device_manager.device_updated.connect (() => {
            record_button.sensitive = get_is_source_connected ();
        });
#endif
    }

    private async void toggle_autosave () {
        if (autosave_switch.active) {
            autosave_expanderrow.expanded = true;

            // Prevent the filechooser shown twice when enabling the autosave
            string autosave_dest = Application.settings.get_string ("autosave-destination");
            if (autosave_dest.length != 0) {
                return;
            }

            // Let the user select the autosave destination
            bool ret = yield destination_chooser_button.present_chooser ();
            if (!ret) {
                autosave_expanderrow.expanded = false;
                autosave_switch.active = false;
            }
        } else {
            autosave_expanderrow.expanded = false;

            // Clear the current destination and disable autosave
            Application.settings.reset ("autosave-destination");
            destination_chooser_button.label = _(DESTINATION_CHOOSER_DEFAULT_LABEL);
        }
    }

    private void remember_autosave_dir (File file) {
        string path = file.get_path ();
        Application.settings.set_string ("autosave-destination", path);
        destination_chooser_button.label = Path.get_basename (path);
        autosave_switch.active = true;
    }

    private bool get_is_source_connected () {
        switch (source_combobox.active_id) {
            case "mic":
                return (device_manager.sources_list.n_items > 0);
            case "system":
                return (device_manager.default_monitor != null);
            case "both":
                return (device_manager.sources_list.n_items > 0) && (device_manager.default_monitor != null);
            default:
                assert_not_reached ();
                // no break, dies if reached
        }
    }

    /**
     * Sets to populate the listitem with widgets.
     *
     * @param object    the listitem to populate
     *
     * @see Gtk.SignalListItemFactory.bind
     */
    private void mic_comborow_factory_setup (Object object) {
        var item = object as Gtk.ListItem;

        var content = new Gtk.Label (null) {
            halign = Gtk.Align.START,
            // Ellipsize if device name is long; otherwise the app window get stretched
            ellipsize = Pango.EllipsizeMode.END,
        };
        item.child = content;
    }

    /**
     * Sets to populate the listitem with widgets.
     *
     * @param object    the listitem to populate
     *
     * @see Gtk.SignalListItemFactory.bind
     */
    private void mic_comborow_factory_bind (Object object) {
        var item = object as Gtk.ListItem;
        var model = item.item as Gst.Device;
        var content = item.child as Gtk.Label;

        content.label = model.display_name;
    }
}
