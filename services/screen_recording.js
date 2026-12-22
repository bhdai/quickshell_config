.pragma library

// Epoch milliseconds parsed from the recording's file name, which capture-screenrecording builds
// with `date +'%Y-%m-%d_%H-%M-%S'`. The name is used because it survives a shell restart during a
// recording. Returns null when the path carries no valid timestamp.
function parseStartTime(path) {
    var match = /(\d{4})-(\d{2})-(\d{2})_(\d{2})-(\d{2})-(\d{2})/.exec(String(path ?? ""));
    if (!match)
        return null;

    var year = Number(match[1]);
    var month = Number(match[2]);
    var day = Number(match[3]);
    var hour = Number(match[4]);
    var minute = Number(match[5]);
    var second = Number(match[6]);

    // Date rolls out-of-range fields over instead of rejecting them.
    if (month < 1 || month > 12 || day < 1 || day > 31 || hour > 23 || minute > 59 || second > 59)
        return null;

    // The file name is in local time.
    var started = new Date(year, month - 1, day, hour, minute, second);
    if (started.getMonth() !== month - 1 || started.getDate() !== day)
        return null;

    return started.getTime();
}

function pad2(value) {
    return value < 10 ? `0${value}` : String(value);
}

function formatElapsed(seconds) {
    var total = Math.floor(Number(seconds));
    if (!Number.isFinite(total) || total < 0)
        total = 0;

    var hours = Math.floor(total / 3600);
    var minutes = Math.floor(total / 60) % 60;
    var remainder = total % 60;

    if (hours > 0)
        return `${hours}:${pad2(minutes)}:${pad2(remainder)}`;
    return `${minutes}:${pad2(remainder)}`;
}
