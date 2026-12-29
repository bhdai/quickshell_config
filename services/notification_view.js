.pragma library

// How notifications are grouped, ordered and labelled wherever they are shown.

function groupKey(notif) {
    return (notif.desktopEntry || notif.appName).toLowerCase();
}

// One group per app, ordered by first appearance in `notifs`.
function group(notifs) {
    const groups = new Map();
    for (const notif of notifs) {
        const key = groupKey(notif);
        if (!groups.has(key))
            groups.set(key, {
                key,
                notifications: [],
                latestNotification: notif,
                count: 0,
                isNew: false,
                critical: false
            });
        const entry = groups.get(key);
        entry.notifications.push(notif);
        entry.count++;
        entry.isNew = entry.isNew || Boolean(notif.isNew);
        entry.critical = entry.critical || Boolean(notif.critical);
        if (notif.time > entry.latestNotification.time)
            entry.latestNotification = notif;
    }
    return [...groups.values()];
}

/**
 * Splits groups into new and earlier ones, each with the latest activity first.
 *
 * `memory` starts as an empty object and is updated in place. It keeps a group where it is when
 * its newest notification is dismissed; otherwise the group would move away from the pointer
 * that is working through it.
 */
function arrange(groups, memory) {
    const kept = {};
    for (const entry of groups) {
        const before = memory[entry.key];
        kept[entry.key] = {
            time: Math.max(before?.time ?? 0, entry.latestNotification.time),
            isNew: entry.isNew || (before?.isNew ?? false)
        };
    }
    for (const key of Object.keys(memory))
        delete memory[key];
    Object.assign(memory, kept);

    const ordered = [...groups].sort((a, b) => memory[b.key].time - memory[a.key].time);
    return {
        fresh: ordered.filter(entry => memory[entry.key].isNew),
        earlier: ordered.filter(entry => !memory[entry.key].isNew)
    };
}

/**
 * The cards to draw for the groups on screen. A group that has gone stays as a `leaving` card
 * next to its old neighbour, so that it can animate out after its notifications have left the
 * service. The caller drops the card when that is done.
 */
function mergeCards(cards, groups) {
    const merged = groups.map(entry => ({ key: entry.key, group: entry, leaving: false }));
    cards.forEach((card, index) => {
        if (merged.some(other => other.key === card.key))
            return;
        const above = index > 0 ? merged.findIndex(other => other.key === cards[index - 1].key) : -1;
        merged.splice(above + 1, 0, { key: card.key, group: card.group, leaving: true });
    });
    return merged;
}

function relativeTime(time, now) {
    const minutes = Math.floor((now - time) / 60000);
    if (minutes < 1)
        return "now";
    if (minutes < 60)
        return `${minutes}m`;
    return `${Math.floor(minutes / 60)}h`;
}

// Quickshell wraps the icon names and file paths that senders put in the image hint.
function unwrapImage(image) {
    return image.replace(/^image:\/\/icon\//, "");
}

// The source of a notification's picture, or "" when its image is only an icon.
function pictureSource(image, home) {
    const plain = unwrapImage(image);
    if (!plain.includes("/") || (plain.endsWith(".svg") && plain.includes("/icons/")))
        return "";
    if (plain.startsWith("~/"))
        return `file://${home}${plain.slice(1)}`;
    return plain.startsWith("/") ? `file://${plain}` : plain;
}
