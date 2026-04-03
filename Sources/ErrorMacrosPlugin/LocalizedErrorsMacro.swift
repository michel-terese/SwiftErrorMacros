import SwiftSyntax
import SwiftSyntaxMacros

public struct LocalizedErrorsMacro {}

// MARK: - MemberMacro

extension LocalizedErrorsMacro: MemberMacro {
    public static func expansion(
        of node: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo protocols: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        guard let enumDecl = declaration.as(EnumDeclSyntax.self) else {
            throw MacroError("@LocalizedErrors can only be applied to enums")
        }

        let cases = extractCases(from: enumDecl)

        let errorDescriptionProp = try generateErrorDescription(cases: cases)
        let failureReasonProp = try generateFailureReason(cases: cases)

        return [
            DeclSyntax(stringLiteral: errorDescriptionProp),
            DeclSyntax(stringLiteral: failureReasonProp),
        ]
    }
}

// MARK: - ExtensionMacro

extension LocalizedErrorsMacro: ExtensionMacro {
    public static func expansion(
        of node: AttributeSyntax,
        attachedTo declaration: some DeclGroupSyntax,
        providingExtensionsOf type: some TypeSyntaxProtocol,
        conformingTo protocols: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws -> [ExtensionDeclSyntax] {
        guard declaration.is(EnumDeclSyntax.self) else {
            return []
        }

        let extensionDecl: DeclSyntax =
            """
            extension \(type.trimmed): LocalizedError {}
            """

        return [extensionDecl.cast(ExtensionDeclSyntax.self)]
    }
}

// MARK: - Case extraction

private struct CaseInfo {
    let name: String
    let associatedValues: [AssociatedValue]
    let description: String
    let reason: String?

    struct AssociatedValue {
        let typeName: String
    }
}

private func extractCases(from enumDecl: EnumDeclSyntax) -> [CaseInfo] {
    var result: [CaseInfo] = []

    for member in enumDecl.memberBlock.members {
        guard let caseDecl = member.decl.as(EnumCaseDeclSyntax.self) else {
            continue
        }

        for element in caseDecl.elements {
            let name = element.name.text

            // Extract associated values
            var associatedValues: [CaseInfo.AssociatedValue] = []
            if let paramClause = element.parameterClause {
                for param in paramClause.parameters {
                    let typeName = param.type.trimmedDescription
                    associatedValues.append(.init(typeName: typeName))
                }
            }

            // Extract @ErrorCase attribute
            let (description, reason) = extractErrorCaseAttribute(from: caseDecl.attributes)

            result.append(CaseInfo(
                name: name,
                associatedValues: associatedValues,
                description: description ?? name,
                reason: reason
            ))
        }
    }

    return result
}

private func extractErrorCaseAttribute(
    from attributes: AttributeListSyntax
) -> (description: String?, reason: String?) {
    for attribute in attributes {
        guard let attr = attribute.as(AttributeSyntax.self),
              let identifier = attr.attributeName.as(IdentifierTypeSyntax.self),
              identifier.name.text == "ErrorCase",
              let arguments = attr.arguments?.as(LabeledExprListSyntax.self)
        else {
            continue
        }

        var description: String?
        var reason: String?

        for (index, arg) in arguments.enumerated() {
            let value = extractStringLiteral(from: arg.expression)

            if arg.label?.text == "reason" {
                reason = value
            } else if index == 0 {
                description = value
            }
        }

        return (description, reason)
    }

    return (nil, nil)
}

private func extractStringLiteral(from expr: ExprSyntax) -> String? {
    if let stringLiteral = expr.as(StringLiteralExprSyntax.self) {
        return stringLiteral.segments.description
    }
    return nil
}

// MARK: - Code generation

private func generateErrorDescription(cases: [CaseInfo]) throws -> String {
    var switchCases: [String] = []

    for caseInfo in cases {
        let pattern = buildPattern(caseInfo: caseInfo, template: caseInfo.description.contains("{") ? caseInfo.description : nil)
        let returnValue = buildInterpolatedString(
            template: caseInfo.description,
            associatedCount: caseInfo.associatedValues.count
        )
        switchCases.append("case \(pattern):\n        return \(returnValue)")
    }

    return """
    var errorDescription: String? {
        switch self {
        \(switchCases.joined(separator: "\n    "))
        }
    }
    """
}

private func generateFailureReason(cases: [CaseInfo]) throws -> String {
    var switchCases: [String] = []

    for caseInfo in cases {
        let resolvedReason = resolveReason(caseInfo: caseInfo)

        switch resolvedReason {
        case .none:
            switchCases.append("case .\(caseInfo.name):\n        return nil")
        case .direct:
            switchCases.append("case .\(caseInfo.name)(let p0):\n        return p0")
        case .template(let template):
            let pattern = buildPattern(caseInfo: caseInfo, template: template)
            let returnValue = buildInterpolatedString(
                template: template,
                associatedCount: caseInfo.associatedValues.count
            )
            switchCases.append("case \(pattern):\n        return \(returnValue)")
        }
    }

    return """
    var failureReason: String? {
        switch self {
        \(switchCases.joined(separator: "\n    "))
        }
    }
    """
}

private enum ResolvedReason {
    case none
    case direct
    case template(String)
}

private func resolveReason(caseInfo: CaseInfo) -> ResolvedReason {
    if let reason = caseInfo.reason {
        if reason == "{0}" && caseInfo.associatedValues.count == 1
            && caseInfo.associatedValues[0].typeName == "String"
        {
            return .direct
        }
        return .template(reason)
    }

    // Default behavior
    if caseInfo.associatedValues.isEmpty {
        return .none
    } else if caseInfo.associatedValues.count == 1
        && caseInfo.associatedValues[0].typeName == "String"
    {
        return .direct
    } else {
        return .none
    }
}

private func buildPattern(caseInfo: CaseInfo, template: String?) -> String {
    if caseInfo.associatedValues.isEmpty {
        return ".\(caseInfo.name)"
    }

    guard let template else {
        return ".\(caseInfo.name)"
    }

    let bindings = (0..<caseInfo.associatedValues.count).map { i in
        template.contains("{\(i)}") ? "let p\(i)" : "_"
    }
    return ".\(caseInfo.name)(\(bindings.joined(separator: ", ")))"
}

private func buildInterpolatedString(template: String, associatedCount: Int) -> String {
    var result = template

    // Replace {0}, {1}, etc. with \\(p0), \\(p1), etc.
    for i in 0..<associatedCount {
        result = result.replacingOccurrences(of: "{\(i)}", with: "\\(p\(i))")
    }

    return "\"\(result)\""
}

// MARK: - Errors

struct MacroError: Error, CustomStringConvertible {
    let description: String

    init(_ description: String) {
        self.description = description
    }
}
