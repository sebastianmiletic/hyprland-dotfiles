.pragma library

var constants = {
    "pi": Math.PI,
    "e": Math.E,
    "tau": Math.PI * 2
};

var functions = {
    "sqrt": Math.sqrt,
    "cbrt": Math.cbrt,
    "abs": Math.abs,
    "sin": Math.sin,
    "cos": Math.cos,
    "tan": Math.tan,
    "asin": Math.asin,
    "acos": Math.acos,
    "atan": Math.atan,
    "sinh": Math.sinh,
    "cosh": Math.cosh,
    "tanh": Math.tanh,
    "ln": Math.log,
    "log": Math.log10,
    "log10": Math.log10,
    "log2": Math.log2,
    "exp": Math.exp,
    "round": Math.round,
    "floor": Math.floor,
    "ceil": Math.ceil
};

function factorial(n) {
    if (!isFinite(n) || Math.floor(n) !== n || n < 0 || n > 170) return NaN;
    var r = 1;
    for (var i = 2; i <= n; i++) r *= i;
    return r;
}

functions["fact"] = factorial;

function tokenize(input) {
    var s = String(input)
        .replace(/×/g, "*").replace(/÷/g, "/").replace(/−/g, "-")
        .replace(/√/g, "sqrt").replace(/,/g, ",")
        .toLowerCase();
    var out = [];
    var i = 0;
    while (i < s.length) {
        var c = s[i];
        if (/\s/.test(c)) { i++; continue; }
        if (/[0-9.]/.test(c)) {
            var j = i;
            while (j < s.length && /[0-9.]/.test(s[j])) j++;
            // scientific notation 1e3 / 2.5e-4
            if (j < s.length && s[j] === "e" && /[0-9+-]/.test(s[j + 1] || "")) {
                var k = j + 1;
                if (s[k] === "+" || s[k] === "-") k++;
                if (/[0-9]/.test(s[k] || "")) {
                    while (k < s.length && /[0-9]/.test(s[k])) k++;
                    j = k;
                }
            }
            var num = Number(s.slice(i, j));
            if (isNaN(num)) return null;
            out.push({ type: "num", value: num });
            i = j;
            continue;
        }
        if (/[a-z]/.test(c)) {
            var j2 = i;
            while (j2 < s.length && /[a-z0-9]/.test(s[j2])) j2++;
            out.push({ type: "ident", value: s.slice(i, j2) });
            i = j2;
            continue;
        }
        if ("+-*/^%()!".indexOf(c) >= 0) {
            out.push({ type: c });
            i++;
            continue;
        }
        return null;
    }
    return out;
}

function evaluate(expression) {
    var tokens = tokenize(expression);
    if (!tokens || tokens.length === 0) return null;
    var pos = 0;

    function peek() { return tokens[pos]; }
    function next() { return tokens[pos++]; }

    function primary() {
        var t = peek();
        if (!t) throw "eof";
        if (t.type === "num") { next(); return t.value; }
        if (t.type === "(") {
            next();
            var v = parseSum();
            if (!peek() || peek().type !== ")") throw "paren";
            next();
            return v;
        }
        if (t.type === "ident") {
            next();
            var name = t.value;
            if (Object.prototype.hasOwnProperty.call(functions, name)) {
                if (peek() && peek().type === "(") {
                    next();
                    var args = [];
                    if (peek() && peek().type !== ")") {
                        args.push(parseSum());
                        while (peek() && peek().type === ",") {
                            next();
                            args.push(parseSum());
                        }
                    }
                    if (!peek() || peek().type !== ")") throw "paren";
                    next();
                    return functions[name].apply(null, args);
                }
                if (name === "pi" || name === "e" || name === "tau") return constants[name];
                throw "func";
            }
            if (name === "min" || name === "max" || name === "pow") {
                if (!peek() || peek().type !== "(") throw "func";
                next();
                var args2 = [];
                if (peek() && peek().type !== ")") {
                    args2.push(parseSum());
                    while (peek() && peek().type === ",") {
                        next();
                        args2.push(parseSum());
                    }
                }
                if (!peek() || peek().type !== ")") throw "paren";
                next();
                if (name === "min") return Math.min.apply(null, args2);
                if (name === "max") return Math.max.apply(null, args2);
                return Math.pow(args2[0], args2[1]);
            }
            if (Object.prototype.hasOwnProperty.call(constants, name)) return constants[name];
            throw "ident";
        }
        throw "token";
    }

    function postfix() {
        var v = primary();
        while (peek() && (peek().type === "%" || peek().type === "!")) {
            var op = next().type;
            v = op === "%" ? v / 100 : factorial(v);
        }
        return v;
    }

    function power() {
        var left = postfix();
        if (peek() && peek().type === "^") {
            next();
            var right = unary();
            return Math.pow(left, right);
        }
        return left;
    }

    function unary() {
        var t = peek();
        if (t && t.type === "-") { next(); return -unary(); }
        if (t && t.type === "+") { next(); return unary(); }
        return power();
    }

    function startsPrimary(t) {
        return t && (t.type === "num" || t.type === "ident" || t.type === "(");
    }

    function term() {
        var v = unary();
        while (peek()) {
            var t = peek();
            if (t.type === "*") { next(); v *= unary(); }
            else if (t.type === "/") { next(); v /= unary(); }
            else if (startsPrimary(t)) { v *= unary(); } // implicit multiplication: 2pi, 3(4)
            else break;
        }
        return v;
    }

    function parseSum() {
        var v = term();
        while (peek()) {
            var t = peek();
            if (t.type === "+") { next(); v += term(); }
            else if (t.type === "-") { next(); v -= term(); }
            else break;
        }
        return v;
    }

    try {
        var value = parseSum();
        if (pos !== tokens.length) return null;
        if (typeof value !== "number" || !isFinite(value)) return null;
        var rounded = Number(value.toPrecision(12));
        if (Math.abs(rounded) !== 0 && (Math.abs(rounded) >= 1e12 || Math.abs(rounded) < 1e-9))
            return rounded.toExponential(6).replace(/\+?0+e/, "e");
        return String(rounded);
    } catch (e) {
        return null;
    }
}
