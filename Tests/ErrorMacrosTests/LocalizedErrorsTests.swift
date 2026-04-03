import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import XCTest

#if canImport(ErrorMacrosPlugin)
import ErrorMacrosPlugin

let testMacros: [String: Macro.Type] = [
    "LocalizedErrors": LocalizedErrorsMacro.self,
    "ErrorCase": ErrorCaseMacro.self,
]
#endif

final class LocalizedErrorsTests: XCTestCase {

    func testSingleStringAssociatedValue() throws {
        #if canImport(ErrorMacrosPlugin)
        assertMacroExpansion(
            """
            @LocalizedErrors
            enum TestError {
                @ErrorCase("Something failed")
                case somethingFailed(String)
            }
            """,
            expandedSource: """
            enum TestError {
                case somethingFailed(String)

                var errorDescription: String? {
                    switch self {
                    case .somethingFailed:
                        return "Something failed"
                    }
                }

                var failureReason: String? {
                    switch self {
                    case .somethingFailed(let p0):
                        return p0
                    }
                }
            }

            extension TestError: LocalizedError {
            }
            """,
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func testNoAssociatedValue() throws {
        #if canImport(ErrorMacrosPlugin)
        assertMacroExpansion(
            """
            @LocalizedErrors
            enum TestError {
                @ErrorCase("Permission denied")
                case permissionDenied
            }
            """,
            expandedSource: """
            enum TestError {
                case permissionDenied

                var errorDescription: String? {
                    switch self {
                    case .permissionDenied:
                        return "Permission denied"
                    }
                }

                var failureReason: String? {
                    switch self {
                    case .permissionDenied:
                        return nil
                    }
                }
            }

            extension TestError: LocalizedError {
            }
            """,
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func testCustomReasonWithPlaceholder() throws {
        #if canImport(ErrorMacrosPlugin)
        assertMacroExpansion(
            """
            @LocalizedErrors
            enum TestError {
                @ErrorCase("Process exited abnormally", reason: "Exit status: {0}")
                case exitFailed(Int32)
            }
            """,
            expandedSource: """
            enum TestError {
                case exitFailed(Int32)

                var errorDescription: String? {
                    switch self {
                    case .exitFailed:
                        return "Process exited abnormally"
                    }
                }

                var failureReason: String? {
                    switch self {
                    case .exitFailed(let p0):
                        return "Exit status: \\(p0)"
                    }
                }
            }

            extension TestError: LocalizedError {
            }
            """,
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func testDescriptionWithPlaceholder() throws {
        #if canImport(ErrorMacrosPlugin)
        assertMacroExpansion(
            """
            @LocalizedErrors
            enum TestError {
                @ErrorCase("Failed to persist mapping for {0}", reason: "{1}")
                case mappingFailed(String, String)
            }
            """,
            expandedSource: """
            enum TestError {
                case mappingFailed(String, String)

                var errorDescription: String? {
                    switch self {
                    case .mappingFailed(let p0, _):
                        return "Failed to persist mapping for \\(p0)"
                    }
                }

                var failureReason: String? {
                    switch self {
                    case .mappingFailed(_, let p1):
                        return "\\(p1)"
                    }
                }
            }

            extension TestError: LocalizedError {
            }
            """,
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func testMultipleCases() throws {
        #if canImport(ErrorMacrosPlugin)
        assertMacroExpansion(
            """
            @LocalizedErrors
            enum TestError {
                @ErrorCase("File not found")
                case fileNotFound(String)

                @ErrorCase("")
                case unknown
            }
            """,
            expandedSource: """
            enum TestError {
                case fileNotFound(String)
                case unknown

                var errorDescription: String? {
                    switch self {
                    case .fileNotFound:
                        return "File not found"
                    case .unknown:
                        return ""
                    }
                }

                var failureReason: String? {
                    switch self {
                    case .fileNotFound(let p0):
                        return p0
                    case .unknown:
                        return nil
                    }
                }
            }

            extension TestError: LocalizedError {
            }
            """,
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }
}
