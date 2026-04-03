import SwiftCompilerPlugin
import SwiftSyntaxMacros

@main
struct ErrorMacrosPlugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [
        ErrorCaseMacro.self,
        LocalizedErrorsMacro.self,
    ]
}
