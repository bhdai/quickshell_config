.pragma library

/**
 * Lays out the tray overflow popup. `pinnedCount` is 0 unless the popup is being edited.
 *
 * Up to `maxPerRow` apps make a single row with the edit button beside it. More than that wrap into
 * a grid, where the edit button takes the last cell and `columns` keeps the rows close to even.
 */
function arrange(pinnedCount, hiddenCount, maxPerRow) {
    if (pinnedCount + hiddenCount <= maxPerRow)
        return { wrapped: false, columns: maxPerRow };

    const cells = Math.max(pinnedCount, hiddenCount + 1);
    return { wrapped: true, columns: Math.ceil(cells / Math.ceil(cells / maxPerRow)) };
}
