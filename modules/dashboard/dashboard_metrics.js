/**
 * The dashboard's dimensions: the chrome every destination shares, and a fixed canvas for each
 * pane. A pane must not size itself from its content, because the card would resize whenever
 * the content changed.
 *
 * A new destination needs its dimensions and entries in CANVAS and TRACK_START here, an entry
 * in the `tabs` list in Dashboard.qml, and a component in DashboardCard.qml. TRACK_START must
 * follow the order of `tabs`.
 */

.pragma library

const MARGIN = 10;
const PAD = 12;
// M3's height for tabs with an icon over a label: 49px of content, 6px above and below, and the
// 3px indicator lane.
const TABBAR_H = 64;
const GAP = 8;

function cardWidth(paneWidth) {
    return paneWidth + 2 * PAD;
}

function cardHeight(paneHeight) {
    return paneHeight + 2 * PAD + TABBAR_H + GAP;
}

const HEADER_H = 72;
const COL_GAP = PAD;

// The edge of a square weather tile. It sets BODY_H, which the calendar shares, and the
// calendar needs just under 348px for its six week rows.
const TILE = 168;
const TILE_COL_W = 3 * TILE + 2 * COL_GAP;
const BODY_H = 2 * TILE + COL_GAP;

const CALENDAR_COL_W = 332;

const CALENDAR_PANE_W = CALENDAR_COL_W + COL_GAP + TILE_COL_W;
const CALENDAR_PANE_H = HEADER_H + GAP + BODY_H;

// The aspect of the panel this shell runs on, because a 16:9 cell would crop every wallpaper
// made for it.
const CELL_ASPECT = 1920 / 1200;
const CELL_W = 160;
const CELL_H = Math.round(CELL_W / CELL_ASPECT);
const CELL_GAP_X = 12;
// At 12 this pane would be taller than the others and enlarge the window.
const CELL_GAP_Y = 8;

const GRID_COLUMNS = 4;
const GRID_ROWS = 4;

const WALLPAPER_PANE_W = GRID_COLUMNS * CELL_W + (GRID_COLUMNS - 1) * CELL_GAP_X;
const WALLPAPER_PANE_H = GRID_ROWS * CELL_H + (GRID_ROWS - 1) * CELL_GAP_Y;

const PERFORMANCE_PANE_W = 872;
const PERFORMANCE_PANE_H = 428;

const CARD_GAP = PAD;

const PERFORMANCE_ROW_H = (PERFORMANCE_PANE_H - CARD_GAP) / 2;
const PERFORMANCE_TOP_CARD_W = (PERFORMANCE_PANE_W - CARD_GAP) / 2;

// The widest card, because its two series change every second and need room to be readable.
const PERFORMANCE_NETWORK_CARD_W = 580;

const PERFORMANCE_STORAGE_CARD_W = PERFORMANCE_PANE_W - PERFORMANCE_NETWORK_CARD_W - CARD_GAP;

const PERFORMANCE_CARD_PAD = 12;

const PERFORMANCE_CARD = {
    cpu: {
        x: 0,
        y: 0,
        width: PERFORMANCE_TOP_CARD_W,
        height: PERFORMANCE_ROW_H
    },
    memory: {
        x: PERFORMANCE_TOP_CARD_W + CARD_GAP,
        y: 0,
        width: PERFORMANCE_TOP_CARD_W,
        height: PERFORMANCE_ROW_H
    },
    network: {
        x: 0,
        y: PERFORMANCE_ROW_H + CARD_GAP,
        width: PERFORMANCE_NETWORK_CARD_W,
        height: PERFORMANCE_ROW_H
    },
    storage: {
        x: PERFORMANCE_NETWORK_CARD_W + CARD_GAP,
        y: PERFORMANCE_ROW_H + CARD_GAP,
        width: PERFORMANCE_STORAGE_CARD_W,
        height: PERFORMANCE_ROW_H
    }
};

// Panes read their size from here, so the window is always large enough for each of them.
const CANVAS = {
    dashboard: {
        width: CALENDAR_PANE_W,
        height: CALENDAR_PANE_H
    },
    wallpaper: {
        width: WALLPAPER_PANE_W,
        height: WALLPAPER_PANE_H
    },
    performance: {
        width: PERFORMANCE_PANE_W,
        height: PERFORMANCE_PANE_H
    }
};

const TRACK_START = {
    dashboard: 0,
    wallpaper: CANVAS.dashboard.width,
    performance: CANVAS.dashboard.width + CANVAS.wallpaper.width
};
const TRACK_W = Object.values(CANVAS).reduce((width, canvas) => width + canvas.width, 0);

// The window is the size of the largest destination and does not follow the card. The
// compositor re-centres a layer surface on every frame that its size animates, which flickers
// at the edges.
const WINDOW_W = Math.max(...Object.values(CANVAS).map(canvas => cardWidth(canvas.width))) + 2 * MARGIN;
const WINDOW_H = Math.max(...Object.values(CANVAS).map(canvas => cardHeight(canvas.height))) + 2 * MARGIN;
