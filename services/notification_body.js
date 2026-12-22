.pragma library

// Any "<" other than one opening a tag that Text.StyledText renders without fetching anything.
const UNSAFE_OPENER = /<(?!\/?(?:a|b|br|em|i|li|ol|p|s|strong|u|ul|h[1-6])(?:[\s\/][^<>]*)?>)/gi;

/**
 * Markup for a Text.StyledText showing a notification body from an untrusted sender. Qt
 * downloads the source of any <img> it parses, so no image tag may survive.
 *
 * Every "<" that does not open an allowlisted tag is escaped after the removal, so a tag that
 * the removal itself reassembles, like "<im<img>g src=x>", ends up as visible text.
 */
function styledBody(body) {
    return String(body ?? "")
        .replace(/<\/?(?:img|span)(?=[\s\/>])[^>]*>/gi, "")
        .replace(UNSAFE_OPENER, "&lt;")
        // StyledText collapses newlines, and most senders use them for their line breaks.
        .replace(/\n/g, "<br>");
}

// One line with the markup removed. Entities are decoded because the result is for
// Text.PlainText, and is unsafe in any other format.
function previewBody(body) {
    return String(body ?? "")
        .replace(/<[^>]*>/g, "")
        .replace(/\n/g, " ")
        .replace(/&lt;/g, "<")
        .replace(/&gt;/g, ">")
        .replace(/&quot;/g, "\"")
        .replace(/&(?:#39|apos);/g, "'")
        .replace(/&amp;/g, "&")
        .trim();
}
