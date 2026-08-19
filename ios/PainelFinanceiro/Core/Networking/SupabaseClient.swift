import Foundation
import Supabase

enum SupabaseConfig {
    struct MissingConfigError: Error {
        let key: String
    }

    static func url(from infoDictionary: [String: Any]?) throws -> URL {
        guard let string = infoDictionary?["SUPABASE_URL"] as? String,
              let url = URL(string: string) else {
            throw MissingConfigError(key: "SUPABASE_URL")
        }
        return url
    }

    static func anonKey(from infoDictionary: [String: Any]?) throws -> String {
        guard let key = infoDictionary?["SUPABASE_ANON_KEY"] as? String, !key.isEmpty else {
            throw MissingConfigError(key: "SUPABASE_ANON_KEY")
        }
        return key
    }

    static var url: URL {
        guard let url = try? url(from: Bundle.main.infoDictionary) else {
            fatalError("SUPABASE_URL ausente/inválida — configure ios/Config/Secrets.xcconfig")
        }
        return url
    }

    static var anonKey: String {
        guard let key = try? anonKey(from: Bundle.main.infoDictionary) else {
            fatalError("SUPABASE_ANON_KEY ausente — configure ios/Config/Secrets.xcconfig")
        }
        return key
    }
}

extension SupabaseClient {
    static let shared = SupabaseClient(supabaseURL: SupabaseConfig.url, supabaseKey: SupabaseConfig.anonKey)
}
