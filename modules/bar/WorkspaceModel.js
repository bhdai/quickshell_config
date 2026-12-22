/**
 * The workspace indicator's counting, filtering and geometry. WorkspaceIndicator.qml converts
 * the live Hyprland objects to plain data first, so this can be tested without a compositor.
 *
 * Positions are computed from a constant stride and never read back from the rendered layout,
 * which may not have settled when a binding evaluates.
 */

.pragma library

// The ceiling is where the keybinds stop: SUPER+1..9 and SUPER+0.
const MIN_SLOTS = 5;
const MAX_SLOTS = 10;

/**
 * The row for one bar.
 *
 * `workspaces` is every workspace Hyprland knows about, as `[{ id, name, windowCount, urgent }]`.
 * `activeId` is the workspace active on this bar's monitor, 0 when it cannot be resolved.
 * `specialName` is the special visible on this monitor, "" when none is.
 *
 * Returns `{ slots: [{ id, occupied, urgent }], activeIndex, special: { name, visible } }`.
 * Slot ids run 1..n contiguously, whether or not a workspace exists behind them. `activeIndex`
 * is -1 when there is no slot to mark: the active workspace is not in the list, or its id is
 * past the ceiling.
 */
function workspaceModel(state) {
    const activeId = state.activeId;

    // Special workspaces are in the list too, with negative ids.
    const ordinals = state.workspaces.filter(workspace => workspace.id >= 1);

    const highest = ordinals.reduce((max, workspace) => Math.max(max, workspace.id), 0);
    const count = Math.min(MAX_SLOTS, Math.max(MIN_SLOTS, highest, activeId));

    const slots = [];
    for (let id = 1; id <= count; ++id) {
        const workspace = ordinals.find(candidate => candidate.id === id);
        slots.push({
            id: id,
            occupied: !!workspace && workspace.windowCount > 0,
            urgent: !!workspace && !!workspace.urgent
        });
    }

    const active = activeId >= 1 && activeId <= count && ordinals.some(workspace => workspace.id === activeId);

    return {
        slots: slots,
        activeIndex: active ? activeId - 1 : -1,
        special: { name: state.specialName, visible: state.specialName !== "" }
    };
}

/**
 * Where the active pill sits and how wide the whole widget is, in pixels.
 *
 * `padding` is measured from the widget's outer edge to the first slot's left edge, so
 * `contentWidth` covers the entire item. With an `activeIndex` of -1 `pillX` is 0, and the
 * caller is expected to hide the pill.
 */
function pillGeometry(row, tokens) {
    const stride = tokens.dotWidth + tokens.spacing;
    const contentWidth = 2 * tokens.padding + row.count * tokens.dotWidth + (row.count - 1) * tokens.spacing;

    if (row.activeIndex < 0)
        return { pillX: 0, contentWidth: contentWidth };

    const slotCentre = tokens.padding + row.activeIndex * stride + tokens.dotWidth / 2;
    return { pillX: slotCentre - tokens.pillWidth / 2, contentWidth: contentWidth };
}

// Hyprland runs in Lua config mode here, where `hyprctl dispatch workspace 3` is an error.
function focusCommand(id) {
    return `hl.dsp.focus({ workspace = ${id} })`;
}

/**
 * The payload of Hyprland's `activespecial` event, as `{ name, monitor }`.
 *
 * The event always names the monitor: `"special:quake,eDP-1"` when a special is raised,
 * `",eDP-1"` when it is dismissed. An empty `name` therefore means that it was hidden.
 *
 * The monitor is the last comma-separated field, not the second: a workspace name may
 * contain a comma and a monitor name may not. A missing monitor field yields `""`, which must
 * not be treated as a match for a screen whose own name failed to resolve.
 */
function parseActiveSpecial(data) {
    const text = data ?? "";
    const split = text.lastIndexOf(",");

    if (split === -1)
        return { name: text, monitor: "" };

    return { name: text.slice(0, split), monitor: text.slice(split + 1) };
}
