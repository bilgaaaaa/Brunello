import Foundation

/// Problems the app can explain to the person in plain words.
enum DiaryError: LocalizedError, Equatable {
    case inviteNotFound
    case inviteExpired
    case tooManyAttempts
    case familyFull
    case alreadyInFamily
    case notSignedIn

    /// Maps the short error words raised by the database functions.
    init?(serverMessage: String) {
        switch serverMessage {
        case "invite_not_found": self = .inviteNotFound
        case "invite_expired": self = .inviteExpired
        case "too_many_attempts": self = .tooManyAttempts
        case "family_full": self = .familyFull
        case "already_in_family": self = .alreadyInFamily
        case "not_signed_in": self = .notSignedIn
        default: return nil
        }
    }

    var errorDescription: String? {
        switch self {
        case .inviteNotFound: "That code does not match any pet, or it has expired. Check it with the other parent."
        case .inviteExpired: "That invite code has expired. Ask the other parent for a new one."
        case .tooManyAttempts: "Too many tries. Wait an hour and try again."
        case .familyFull: "This pet already has two parents, so the code no longer works."
        case .alreadyInFamily: "This phone is already part of a pet's family."
        case .notSignedIn: "The app could not sign in. Close it and open it again."
        }
    }
}
