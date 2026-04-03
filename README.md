# ErrorMacros

A Swift macro package that automatically generates [`LocalizedError`](https://developer.apple.com/documentation/foundation/localizederror) conformance for enums. Instead of manually implementing `errorDescription` and `failureReason` for every error type, annotate your enum and its cases with two macros and let the compiler do the rest.

## Macros

### `@LocalizedErrors`

Applied to an `enum`. Generates:

- An `extension` conforming the enum to `LocalizedError`
- `errorDescription` and `failureReason` computed properties with a `switch` over all cases

### `@ErrorCase(_ description:reason:)`

Applied to individual `case` declarations inside the enum. Provides:

- **`description`** — the user-facing error description (`errorDescription`).
- **`reason`** *(optional)* — the failure reason (`failureReason`). Supports `{0}`, `{1}`, … placeholders that reference associated values by position.

**Default `reason` behavior** when `reason` is omitted:

| Associated values | Generated `failureReason` |
|---|---|
| None | `nil` |
| Single `String` | The string value itself |
| Anything else | `nil` |

## Installation

Add the package as a local dependency in your `Package.swift` or Xcode project:

```swift
.package(path: "../ErrorMacros")
```

Then add `"ErrorMacros"` to the target's `dependencies`.

## Usage

```swift
import ErrorMacros

@LocalizedErrors
enum NetworkError {
    // Single String associated value — used as failureReason automatically
    @ErrorCase("The request failed")
    case requestFailed(String)

    // No associated value — failureReason is nil
    @ErrorCase("No internet connection")
    case offline

    // Custom reason with a placeholder
    @ErrorCase("Server returned an error", reason: "HTTP status: {0}")
    case serverError(Int)

    // Placeholders in both description and reason
    @ErrorCase("Failed to decode {0}", reason: "{1}")
    case decodingFailed(String, String)
}
```

The macro expands to:

```swift
enum NetworkError {
    case requestFailed(String)
    case offline
    case serverError(Int)
    case decodingFailed(String, String)

    var errorDescription: String? {
        switch self {
        case .requestFailed:
            return "The request failed"
        case .offline:
            return "No internet connection"
        case .serverError:
            return "Server returned an error"
        case .decodingFailed(let p0, _):
            return "Failed to decode \(p0)"
        }
    }

    var failureReason: String? {
        switch self {
        case .requestFailed(let p0):
            return p0
        case .offline:
            return nil
        case .serverError(let p0):
            return "HTTP status: \(p0)"
        case .decodingFailed(_, let p1):
            return "\(p1)"
        }
    }
}

extension NetworkError: LocalizedError {}
```

## Requirements

- Swift 6.0+
- macOS 13+
