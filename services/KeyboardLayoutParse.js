.pragma library

/**
 * The xkb code of the layout in effect, read from `hyprctl devices -j`. Returns "" for anything
 * unusable and never throws, because the lock screen shows the result.
 *
 * `layout` is the configured list ("us,de") and is the same on every keyboard, including devices
 * such as the power button. `main` marks the keyboard receiving input, and its
 * `active_layout_index` picks the entry in effect.
 */
function activeLayout(devicesJson) {
    let devices;
    try {
        devices = JSON.parse(devicesJson);
    } catch (error) {
        return "";
    }

    const keyboards = devices?.keyboards ?? [];
    const keyboard = keyboards.find(k => k.main) ?? keyboards[0];
    if (!keyboard)
        return "";

    const layouts = String(keyboard.layout ?? "").split(",").map(l => l.trim()).filter(l => l);
    return layouts[keyboard.active_layout_index ?? 0] ?? layouts[0] ?? "";
}
