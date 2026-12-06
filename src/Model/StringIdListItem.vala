/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2018-2026 Ryo Nakano <ryonakaknock3@gmail.com>
 */

public class Model.StringIdListItem : Object {
    public string id { get; construct; }
    public string display_text { get; construct; }

    public bool is_selected { get; set; default = false; }

    public StringIdListItem (string id, string display_text) {
        Object (
            id: id,
            display_text: display_text
        );
    }
}
