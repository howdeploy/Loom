import LoomCore

extension Codegen {
    mutating func lintAnimatedLayout(_ node: Node, modifiers: ArraySlice<Modifier>, scope: Scope) {
        guard modifiers.count >= 2,
              case let .constant(curve)? = node.prop(.animation), LoomCurve.parse(curve).0 > 0,
              let margin = modifiers.first(where: { $0.name == "margin" }), margin.args.count == 2,
              node.prop(.geometryBinding) == nil, node.prop(.sticky) == nil,
              node.children.contains(where: { child in
                  let kind = nodes[Int(child)].kind
                  return kind == .forEach || kind == .list || kind == .hlist
              }) else { return }

        func side(_ key: PropKey) -> ExprAST? {
            guard case .expr? = node.prop(key) else { return nil }
            for argument in margin.args {
                if let label = argument.label, Self.marginLabels[label] == key,
                   case let .expr(value) = argument.value { return value }
            }
            return nil
        }

        for (start, end, offset, axis) in [(PropKey.marginTop, PropKey.marginBottom, PropKey.offsetY, "y"), (.marginLeading, .marginTrailing, .offsetX, "x")] {
            guard node.prop(offset) == nil, let a = side(start), let b = side(end), let shift = Self.marginShift(a, b) else { continue }
            reportLostInput("Animating opposite margins makes Loom lay out the rows again and can drop frames. Keep the total margin at the \(axis == "x" ? "trailing" : "bottom") edge and move the rows with .offset(\(axis): \(shift)) (loom docs animation).", at: margin.loc, scope: scope, strict: false)
        }
    }

    private static func marginShift(_ start: ExprAST, _ end: ExprAST) -> String? {
        switch (start, end) {
        case let (.ident(name, _), .unary(.neg, .ident(other, _))) where name == other:
            return name
        case let (.ident(name, _), .binary(.sub, .literal(total), .ident(other, _))) where name == other && total.asFiniteDouble != nil:
            return name
        case let (.ternary(.ident(flag, _), .literal(a), .literal(b)), .ternary(.ident(other, _), .literal(c), .literal(d)))
            where flag == other && a == d && b == c && a.asFiniteDouble != nil && b.asFiniteDouble != nil && a != b:
            return "\(flag) ? \(a.text) : \(b.text)"
        default:
            return nil
        }
    }
}
