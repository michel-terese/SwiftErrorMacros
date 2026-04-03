import Foundation

/// Annotates an enum case with its localized error description and optional failure reason.
///
/// Use `{0}`, `{1}`, etc. as placeholders for associated values in both
/// `description` and `reason` strings.
///
/// If `reason` is omitted:
/// - A single `String` associated value is used directly as the failure reason.
/// - No associated values results in a `nil` failure reason.
///
/// Example:
/// ```swift
/// @ErrorCase("Failed to start the game")
/// case startGameFailed(String)
///
/// @ErrorCase("Game exited with a non-zero status", reason: "Exit status: {0}")
/// case gameExitFailed(Int32)
/// ```
@attached(peer)
public macro ErrorCase(_ description: String, reason: String? = nil) =
    #externalMacro(module: "ErrorMacrosPlugin", type: "ErrorCaseMacro")

/// Generates `LocalizedError` conformance for an enum whose cases
/// are annotated with `@ErrorCase`.
///
/// This macro produces:
/// - An extension adding `LocalizedError` conformance
/// - `errorDescription` and `failureReason` computed properties
///
/// Example:
/// ```swift
/// @LocalizedErrors
/// enum MyError {
///     @ErrorCase("Something went wrong")
///     case genericFailure(String)
/// }
/// ```
@attached(member, names: named(errorDescription), named(failureReason))
@attached(extension, conformances: LocalizedError)
public macro LocalizedErrors() =
    #externalMacro(module: "ErrorMacrosPlugin", type: "LocalizedErrorsMacro")
