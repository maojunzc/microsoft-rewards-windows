'use strict'

// Minimal JSONC support: strips // and /* */ comments plus trailing commas.
// Used so config.json can ship with beginner-friendly Chinese comments.

function stripJsonComments(input) {
    let out = ''
    let inString = false
    let inLine = false
    let inBlock = false
    let escaped = false

    for (let i = 0; i < input.length; i++) {
        const ch = input[i]
        const next = input[i + 1]

        if (inLine) {
            if (ch === '\n' || ch === '\r') {
                inLine = false
                out += ch
            }
            continue
        }

        if (inBlock) {
            if (ch === '*' && next === '/') {
                inBlock = false
                i++
            }
            continue
        }

        if (inString) {
            out += ch
            if (escaped) escaped = false
            else if (ch === '\\') escaped = true
            else if (ch === '"') inString = false
            continue
        }

        if (ch === '"') {
            inString = true
            out += ch
            continue
        }

        if (ch === '/' && next === '/') {
            inLine = true
            i++
            continue
        }

        if (ch === '/' && next === '*') {
            inBlock = true
            i++
            continue
        }

        out += ch
    }

    return out
}

function stripTrailingCommas(input) {
    let out = ''
    let inString = false
    let escaped = false

    for (let i = 0; i < input.length; i++) {
        const ch = input[i]

        if (inString) {
            out += ch
            if (escaped) escaped = false
            else if (ch === '\\') escaped = true
            else if (ch === '"') inString = false
            continue
        }

        if (ch === '"') {
            inString = true
            out += ch
            continue
        }

        if (ch === ',') {
            let j = i + 1
            while (j < input.length && /\s/.test(input[j])) j++
            const next = input[j]
            if (next === '}' || next === ']') continue
        }

        out += ch
    }

    return out
}

function parseJsonc(input) {
    return JSON.parse(stripTrailingCommas(stripJsonComments(String(input))))
}

module.exports = { parseJsonc, stripJsonComments, stripTrailingCommas }
