.pragma library

// Gaming mode turns blur off, so blur being off is what identifies it. Returns null for output
// that cannot be parsed.
function activeFromBlurOption(text) {
    let option;
    try {
        option = JSON.parse(text);
    } catch (error) {
        return null;
    }

    return typeof option?.bool === "boolean" ? !option.bool : null;
}
