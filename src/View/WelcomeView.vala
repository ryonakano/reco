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

    private Widget.ComboRow source_comborow;
    private Adw.SpinRow delay_spinrow;
    private Adw.SwitchRow autosave_switchrow;
    private Widget.FolderChooserButton destination_chooser_button;
    private Gtk.Button record_button;

    public WelcomeView () {
    }

    construct {
        device_manager = Manager.DeviceManager.get_default ();

        /*************************************************/
        /* Source                                        */
        /*************************************************/
        var source_list = new ListStore (typeof (Model.StringIdListItem));
        source_list.append (new Model.StringIdListItem ("mic", _("Microphone")));
        source_list.append (new Model.StringIdListItem ("system", _("System")));
        source_list.append (new Model.StringIdListItem ("both", _("Both")));

        source_comborow = new Widget.ComboRow () {
            title = _("_Record From"),
            use_underline = true,
            model = source_list,
        };

        var mic_comborow_factory = new Gtk.SignalListItemFactory ();
        mic_comborow_factory.bind.connect (mic_comborow_factory_bind);
        mic_comborow_factory.setup.connect (mic_comborow_factory_setup);

        var mic_comborow = new Adw.ComboRow () {
            title = _("_Microphone"),
            use_underline = true,
            model = device_manager.sources_list,
            factory = mic_comborow_factory,
        };

        var mono_toggle = new Adw.Toggle () {
            name = "mono",
            label = _("Mo_no"),
            use_underline = true,
        };
        var stereo_toggle = new Adw.Toggle () {
            name = "stereo",
            label = _("_Stereo"),
            use_underline = true,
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
        delay_spinrow = new Adw.SpinRow.with_range (0, 15, 1) {
            title = _("_Delay in Seconds"),
            use_underline = true,
        };

        var length_spinrow = new Adw.SpinRow.with_range (0, 600, 1) {
            title = _("_Length in Seconds"),
            use_underline = true,
        };

        var timer_group = new Adw.PreferencesGroup () {
            title = _("Timer"),
        };
        timer_group.add (delay_spinrow);
        timer_group.add (length_spinrow);

        /*************************************************/
        /* Saving                                        */
        /*************************************************/
        var format_list = new ListStore (typeof (Model.StringIdListItem));
        format_list.append (new Model.StringIdListItem ("alac", _("ALAC")));
        format_list.append (new Model.StringIdListItem ("flac", _("FLAC")));
        format_list.append (new Model.StringIdListItem ("mp3", _("MP3")));
        format_list.append (new Model.StringIdListItem ("ogg", _("Ogg Vorbis")));
        format_list.append (new Model.StringIdListItem ("opus", _("Opus")));
        format_list.append (new Model.StringIdListItem ("wav", _("WAV")));

        var format_comborow = new Widget.ComboRow () {
            title = _("_Format"),
            use_underline = true,
            model = format_list,
        };

        var metadata_switchrow = new Adw.SwitchRow () {
            title = _("Add _Metadata"),
            use_underline = true,
            subtitle = _("Add record year and your real name in recording files"),
        };

        autosave_switchrow = new Adw.SwitchRow () {
            title = _("_Autosave"),
            use_underline = true,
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
            autosave_switchrow.active = true;
            destination_chooser_button.label = Path.get_basename (autosave_path);
        }

        var autosave_dest_row = new Adw.ActionRow () {
            title = _("_Destination"),
            use_underline = true,
            activatable_widget = destination_chooser_button,
        };
        autosave_dest_row.add_suffix (destination_chooser_button);

        var saving_group = new Adw.PreferencesGroup () {
            title = _("Saving"),
        };
        saving_group.add (format_comborow);
        saving_group.add (metadata_switchrow);
        saving_group.add (autosave_switchrow);
        saving_group.add (autosave_dest_row);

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
        Application.settings.bind ("source", source_comborow, "active-id", SettingsBindFlags.DEFAULT);
        Application.settings.bind ("format", format_comborow, "active-id", SettingsBindFlags.DEFAULT);
        Application.settings.bind ("add-metadata", metadata_switchrow, "active", SettingsBindFlags.DEFAULT);
        Application.settings.bind ("channel", chan_toggles, "active-name", SettingsBindFlags.DEFAULT);
        // Make mic_comborow insensitive if selected source is system and sensitive otherwise
        source_comborow.bind_property ("selected", mic_comborow, "sensitive",
            BindingFlags.DEFAULT | BindingFlags.SYNC_CREATE,
            (binding, from_value, ref to_value) => {
                var selected = (uint) from_value;
                to_value.set_boolean (selected != Define.SourceID.SYSTEM);
                return true;
            }
        );
        device_manager.bind_property ("default_source_pos", mic_comborow, "selected", BindingFlags.SYNC_CREATE);
        // TODO: Specify selected microphone not via DeviceManager which shouldn't know anything about UI
        mic_comborow.bind_property ("selected", device_manager, "selected_source_pos", BindingFlags.SYNC_CREATE);
        autosave_switchrow.bind_property ("active", autosave_dest_row, "sensitive",
            BindingFlags.DEFAULT | BindingFlags.SYNC_CREATE);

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

        source_comborow.notify["selected"].connect (() => {
            record_button.sensitive = get_is_source_connected ();
        });

        autosave_switchrow.notify["active"].connect (toggle_autosave);

        destination_chooser_button.folder_set.connect (remember_autosave_dir);

        record_button.clicked.connect (() => {
            start_recording ((uint) delay_spinrow.value);
        });

        device_manager.device_updated.connect (() => {
            record_button.sensitive = get_is_source_connected ();
        });
    }

    private async void toggle_autosave () {
        if (autosave_switchrow.active) {
            // Prevent the filechooser shown twice when enabling the autosave
            string autosave_dest = Application.settings.get_string ("autosave-destination");
            if (autosave_dest.length != 0) {
                return;
            }

            // Let the user select the autosave destination
            bool ret = yield destination_chooser_button.present_chooser ();
            if (!ret) {
                autosave_switchrow.active = false;
            }
        } else {
            // Clear the current destination and disable autosave
            Application.settings.reset ("autosave-destination");
            destination_chooser_button.label = _(DESTINATION_CHOOSER_DEFAULT_LABEL);
        }
    }

    private void remember_autosave_dir (File file) {
        string path = file.get_path ();
        Application.settings.set_string ("autosave-destination", path);
        destination_chooser_button.label = Path.get_basename (path);
        autosave_switchrow.active = true;
    }

    private bool get_is_source_connected () {
        switch (source_comborow.selected) {
            case Define.SourceID.MIC:
                return (device_manager.sources_list.n_items > 0);
            case Define.SourceID.SYSTEM:
                return (device_manager.default_monitor != null);
            case Define.SourceID.BOTH:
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
