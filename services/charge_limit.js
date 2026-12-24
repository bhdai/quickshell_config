.pragma library

// Returns the percentage TLP is configured to stop charging `battery` at, or 0 when it has no
// limit. `config` is TLP's config files concatenated in the order TLP reads them, since the last
// assignment wins.
function parseStopThreshold(config, battery) {
    const assignment = new RegExp(`^\\s*STOP_CHARGE_THRESH_${battery}\\s*=\\s*"?(\\d+)"?`);
    let percent = 0;
    for (const line of config.split("\n")) {
        const match = assignment.exec(line);
        if (match)
            percent = Number(match[1]);
    }
    return percent < 100 ? percent : 0;
}

function formatDuration(seconds) {
    const minutes = Math.round(seconds / 60);
    if (minutes < 60)
        return `${minutes}m`;
    return `${Math.floor(minutes / 60)}h ${minutes % 60}m`;
}

// Percentages are 0..1 fractions, `capacity` is in Wh and `rate` in W. Returns 0 when there is
// nothing to estimate from. UPower's own estimate is always for a full battery, not for a limit.
function secondsToTarget(percentage, target, capacity, rate) {
    // A rate this low makes the estimate meaningless.
    if (rate <= 0.01 || percentage >= target)
        return 0;
    return (target - percentage) * capacity / rate * 3600;
}
