"""Gera os vetores de oráculo de calc.number (ADR-0002).

Oráculo: biblioteca padrão `decimal` do Python 3.14.10 (via uv), contexto
prec=50, rounding=ROUND_HALF_EVEN, com arredondamento na entrada
(create_decimal) e em cada operação — o contrato de calc.number.

Uso: uv run --no-project python pkg/number/oracle/gen_vectors.py \
         > pkg/number/oracle/vectors.blood
"""
import decimal
import math
import random
import sys

PREC = 50
CTX = decimal.Context(prec=PREC, rounding=decimal.ROUND_HALF_EVEN)


def canonical(x: decimal.Decimal) -> str:
    if x == 0:
        return "0"
    sign, digits, exp = x.as_tuple()
    digits = list(digits)
    while digits and digits[-1] == 0:
        digits.pop()
        exp += 1
    if not digits:
        return "0"
    ds = "".join(str(d) for d in digits)
    n = len(ds)
    point = n + exp
    s = "-" if sign else ""
    if exp >= 0:
        return s + ds + "0" * exp
    if point > 0:
        return s + ds[:point] + "." + ds[point:]
    return s + "0." + "0" * (-point) + ds


def parse(s: str) -> decimal.Decimal:
    return CTX.create_decimal(s)


def rand_num(rng: random.Random) -> str:
    ndig = rng.choice([1, 2, 3, 5, 10, 20, 49, 50, 51, 55, 60, 70])
    digits = "".join(rng.choice("0123456789") for _ in range(ndig)).lstrip("0")
    if not digits:
        digits = "7"
    exp = rng.choice([-12, -8, -3, -1, 0, 0, 1, 2, 5, 10])
    sign = rng.choice(["", "", "-"])
    style = rng.random()
    if style < 0.35:
        return f"{sign}{digits}e{exp}"
    point = rng.randint(1, len(digits))
    if rng.random() < 0.5:
        body = digits[:point] + ("." + digits[point:] if point < len(digits) else "")
    else:
        body = digits
        exp = 0
    return f"{sign}{body}" + (f"e{exp}" if exp != 0 and style >= 0.35 else "")


def esc(s: str) -> str:
    return s.replace("\\", "\\\\").replace('"', '\\"')


def emit(op, a, b, want):
    return (
        f'    OracleCase {{ op: "{op}", a: "{esc(a)}", b: "{esc(b)}", '
        f'want: "{esc(want)}" }},'
    )


def main():
    rng = random.Random(20261230)
    rows = []
    fixed = [
        ("add", "0.1", "0.2"),
        ("add", "1", "2"),
        ("add", "-1.5", "0.25"),
        ("add", "100000000000000000000", "1"),
        ("add", "99999999999999999999999999999999999999999999999999", "1"),
        ("add", "12345678901234567890123456789012345678901234567890.5", "0.5"),
        ("sub", "1", "1"),
        ("sub", "100", "0.001"),
        ("sub", "1", "2"),
        ("sub", "0.3", "0.1"),
        ("mul", "1.5", "2"),
        ("mul", "0.1", "0.1"),
        ("mul", "-0.5", "-0.5"),
        ("mul", "12345678901234567890", "98765432109876543210"),
        (
            "mul",
            "1.23456789012345678901234567890123456789012345678901",
            "1.00000000000000000000000000000000000000000000000001",
        ),
        ("div", "1", "3"),
        ("div", "2", "3"),
        ("div", "1", "7"),
        ("div", "10", "3"),
        ("div", "-1", "3"),
        ("div", "1", "0.5"),
        ("div", "1", "8"),
        ("div", "0", "5"),
        ("div", "99999999999999999999999999999999999999999999999999", "7"),
        (
            "div",
            "1.0000000000000000000000000000000000000000000000001",
            "3.0000000000000000000000000000000000000000000000003",
        ),
        ("parse", "1." + "0" * 48 + "5", ""),
        ("parse", "1." + "0" * 48 + "50", ""),
        ("parse", "1." + "0" * 49 + "5", ""),
        ("parse", "9.99999999999999999999999999999999999999999999999995", ""),
        ("parse", "-0.000", ""),
        ("parse", "+123.4500e-3", ""),
        ("parse", "1e10", ""),
        ("parse", "1e-10", ""),
    ]
    for op, a, b in fixed:
        da = parse(a)
        if op == "parse":
            want = canonical(da)
        else:
            db = parse(b)
            if op == "add":
                want = canonical(CTX.add(da, db))
            elif op == "sub":
                want = canonical(CTX.subtract(da, db))
            elif op == "mul":
                want = canonical(CTX.multiply(da, db))
            else:
                want = canonical(CTX.divide(da, db))
        rows.append(emit(op, a, b, want))
    for op in ["add", "sub", "mul", "div", "parse"]:
        for _ in range(36):
            a = rand_num(rng)
            da = parse(a)
            if op == "parse":
                rows.append(emit("parse", a, "", canonical(da)))
                continue
            b = rand_num(rng)
            db = parse(b)
            if op == "div" and db == 0:
                b = "7"
                db = parse(b)
            if op == "add":
                want = canonical(CTX.add(da, db))
            elif op == "sub":
                want = canonical(CTX.subtract(da, db))
            elif op == "mul":
                want = canonical(CTX.multiply(da, db))
            else:
                want = canonical(CTX.divide(da, db))
            rows.append(emit(op, a, b, want))
    for a in [
        "0",
        "1",
        "2",
        "4",
        "9",
        "0.25",
        "0.0001",
        "0.5",
        "2.5",
        "100",
        "1e100",
        "1e-100",
        "12345678901234567890123456789012345678901234567890",
        "99999999999999999999999999999999999999999999999999",
    ]:
        rows.append(emit("sqrt", a, "", canonical(CTX.sqrt(parse(a)))))
    for n in [0, 1, 2, 3, 5, 10, 20, 25, 50, 100, 170, 200, 500, 1000]:
        rows.append(emit("factorial", str(n), "", canonical(CTX.create_decimal(str(math.factorial(n))))))
    for _ in range(36):
        a = rand_num(rng).lstrip("-")
        if parse(a) == 0:
            a = "2.5"
        rows.append(emit("sqrt", a, "", canonical(CTX.sqrt(parse(a)))))
    for _ in range(36):
        n = rng.randint(0, 200)
        rows.append(emit("factorial", str(n), "", canonical(CTX.create_decimal(str(math.factorial(n))))))
    out = []
    out.append("// Gerado por pkg/number/oracle/gen_vectors.py — NÃO EDITAR À MÃO.")
    out.append("// Oráculo: Python 3.14.10 (stdlib decimal), Context(prec=50, ROUND_HALF_EVEN).")
    out.append(f"// Gerador: uv run --no-project python pkg/number/oracle/gen_vectors.py")
    out.append("namespace calc.number")
    out.append("")
    out.append("pub struct OracleCase { pub op: str, pub a: str, pub b: str, pub want: str }")
    out.append("")
    out.append("pub fn oracle_cases() -> Vec<OracleCase> {")
    out.append("    [")
    out.extend(rows)
    out.append("    ]")
    out.append("}")
    sys.stdout.write("\n".join(out) + "\n")


if __name__ == "__main__":
    main()
