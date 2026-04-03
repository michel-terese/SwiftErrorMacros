import SwiftSyntax
import SwiftSyntaxMacros

/// A peer macro that serves as an annotation on enum cases.
/// It does not produce any expansion itself — its arguments are read
/// by the `@LocalizedErrors` macro on the parent enum.
public struct ErrorCaseMacro: PeerMacro {
    public static func expansion(
        of node: AttributeSyntax,
        providingPeersOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        []
    }
}
