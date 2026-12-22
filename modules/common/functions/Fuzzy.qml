pragma Singleton
import Quickshell
import "fuzzysort.js" as FuzzySort

// Exposes the fuzzysort JavaScript library as a singleton importable through `qs.*`.
Singleton {
    function go(...args) {
        return FuzzySort.go(...args)
    }

    function prepare(...args) {
        return FuzzySort.prepare(...args)
    }
}
