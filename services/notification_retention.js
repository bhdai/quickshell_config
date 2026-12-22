.pragma library

const RETENTION_MS = 24 * 60 * 60 * 1000;
const HISTORY_LIMIT = 100;

// `entries` is newest first, each with `time` in milliseconds since the epoch.
function retain(entries, now) {
    const cutoff = now - RETENTION_MS;
    return entries.filter(entry => entry.time > cutoff).slice(0, HISTORY_LIMIT);
}

// The `transient` hint asks for a notification not to be persisted.
function persistable(entries) {
    return entries.filter(entry => !entry.isTransient);
}

// The stored entries, or null when the file does not hold a list.
function parseHistory(text) {
    try {
        const entries = JSON.parse(text);
        return Array.isArray(entries) ? entries.filter(entry => entry !== null && typeof entry === "object") : null;
    } catch (error) {
        return null;
    }
}
