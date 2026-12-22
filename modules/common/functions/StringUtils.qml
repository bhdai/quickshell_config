pragma Singleton
import Quickshell

Singleton {
    id: root

    function escapeHtml(str) {
        if (typeof str !== 'string')
            return str;
        return str.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;').replace(/'/g, '&#39;');
    }

    function cleanPrefix(str, prefix) {
        if (str.startsWith(prefix)) {
            return str.slice(prefix.length);
        }
        return str;
    }

    // Strips the numeric id and tab that prefix each `cliphist list` line.
    function cleanCliphistEntry(str) {
        return str.replace(/^\d+\t/, "");
    }

    // Strips only the first entry of `prefixes` that matches.
    function cleanOnePrefix(str, prefixes) {
        for (let i = 0; i < prefixes.length; ++i) {
            if (str.startsWith(prefixes[i])) {
                return str.slice(prefixes[i].length);
            }
        }
        return str;
    }

    // Escapes `str` for use inside a single-quoted shell string. The caller supplies the
    // surrounding quotes.
    function shellSingleQuoteEscape(str) {
        return String(str).replace(/'/g, "'\\''");
    }
}
