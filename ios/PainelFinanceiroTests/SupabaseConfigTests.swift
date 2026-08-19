import XCTest
@testable import PainelFinanceiro

final class SupabaseConfigTests: XCTestCase {
    func test_url_parsesValidURLFromInfoDictionary() throws {
        let url = try SupabaseConfig.url(from: ["SUPABASE_URL": "https://xyz.supabase.co"])
        XCTAssertEqual(url.absoluteString, "https://xyz.supabase.co")
    }

    func test_url_throwsWhenMissing() {
        XCTAssertThrowsError(try SupabaseConfig.url(from: [:]))
    }

    func test_anonKey_returnsValueFromInfoDictionary() throws {
        let key = try SupabaseConfig.anonKey(from: ["SUPABASE_ANON_KEY": "abc123"])
        XCTAssertEqual(key, "abc123")
    }

    func test_anonKey_throwsWhenEmpty() {
        XCTAssertThrowsError(try SupabaseConfig.anonKey(from: ["SUPABASE_ANON_KEY": ""]))
    }
}
