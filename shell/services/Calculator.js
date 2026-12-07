.pragma library

// Bounded recursive-descent arithmetic, never JavaScript evaluation.
function calculate(source) {
    if (source.length > 200 || !/^[\d\s.+\-*/%()^]+$/.test(source)) throw new Error("Use numbers, parentheses and arithmetic operators")
    var tokens = source.match(/(?:\d+(?:\.\d*)?|\.\d+)|[()+\-*/%^]/g) || []
    if (tokens.length > 128) throw new Error("Expression is too long")
    var position = 0, depth = 0
    function bounded(value) { if (!isFinite(value) || Math.abs(value) > 1e15) throw new Error("Result exceeds arithmetic bounds"); return value }
    function atom() {
        if (++depth > 24) throw new Error("Too many nested expressions")
        var token = tokens[position++], value
        if (token === "(") { value = sum(); if (tokens[position++] !== ")") throw new Error("Missing closing parenthesis") }
        else if (token !== undefined && /^\d|^\./.test(token)) value = Number(token)
        else throw new Error("Expected a number")
        depth--; return bounded(value)
    }
    function power() {
        var value = atom()
        if (tokens[position] === "^") {
            position++; var exponent = unary()
            if (Math.abs(exponent) > 100) throw new Error("Exponent exceeds bounds")
            value = bounded(Math.pow(value, exponent))
        }
        return value
    }
    function unary() {
        if (tokens[position] === "+" || tokens[position] === "-") {
            var negative = tokens[position++] === "-"
            if (++depth > 24) throw new Error("Too many unary operators")
            var value = unary(); depth--; return negative ? -value : value
        }
        return power()
    }
    function product() {
        var value = unary()
        while (["*","/","%"].indexOf(tokens[position]) >= 0) {
            var operator = tokens[position++], right = unary()
            if ((operator === "/" || operator === "%") && right === 0) throw new Error("Division by zero")
            value = bounded(operator === "*" ? value * right : operator === "/" ? value / right : value % right)
        }
        return value
    }
    function sum() {
        var value = product()
        while (tokens[position] === "+" || tokens[position] === "-") {
            var operator = tokens[position++], right = product()
            value = bounded(operator === "+" ? value + right : value - right)
        }
        return value
    }
    var value = sum()
    if (position !== tokens.length) throw new Error("Unexpected token")
    return String(Number(value.toPrecision(12)))
}
