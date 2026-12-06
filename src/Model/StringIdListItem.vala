/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2018-2026 Ryo Nakano <ryonakaknock3@gmail.com>
 */

/**
 * A list item model for {@link Widget.ComboRow}.
 */
public class Model.StringIdListItem : Object {
    /**
     * A string ID for this item.
     */
    public string id { get; construct; }
    /**
     * A text for display, normally translatable string.
     */
    public string display_text { get; construct; }

    /**
     * Whether this item is selected.
     *
     * Note: This is meant to be used by {@link Widget.ComboRow} internally,
     * so you don't need to read or write normally.
     */
    public bool is_selected { get; set; default = false; }

    /**
     * Creates a new {@link Model.StringIdListItem}.
     *
     * @param id            A string ID for this item.
     * @param display_text  A text for display, normally translatable string.
     *
     * @return              A new {@link Model.StringIdListItem}
     */
    public StringIdListItem (string id, string display_text) {
        Object (
            id: id,
            display_text: display_text
        );
    }
}
