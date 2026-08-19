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

    func test_url_throwsWhenEmpty() {
        XCTAssertThrowsError(try SupabaseConfig.url(from: ["SUPABASE_URL": ""]))
    }

    // "https:" é o resultado de esquecer o escape "$()" no Secrets.xcconfig:
    // parseia como URL válida, mas não tem host.
    func test_url_throwsWhenSchemeOnlyWithoutHost() {
        XCTAssertThrowsError(try SupabaseConfig.url(from: ["SUPABASE_URL": "https:"]))
    }

    func test_url_throwsWhenNotAURL() {
        XCTAssertThrowsError(try SupabaseConfig.url(from: ["SUPABASE_URL": "not a url"]))
    }

    func test_url_throwsWhenBareHostnameWithoutScheme() {
        XCTAssertThrowsError(try SupabaseConfig.url(from: ["SUPABASE_URL": "SEU-PROJETO.supabase.co"]))
    }

    func test_url_throwsWhenSchemeIsNotHTTPS() {
        XCTAssertThrowsError(try SupabaseConfig.url(from: ["SUPABASE_URL": "http://xyz.supabase.co"]))
    }

    func test_anonKey_returnsValueFromInfoDictionary() throws {
        let key = try SupabaseConfig.anonKey(from: ["SUPABASE_ANON_KEY": "abc123"])
        XCTAssertEqual(key, "abc123")
    }

    func test_anonKey_throwsWhenEmpty() {
        XCTAssertThrowsError(try SupabaseConfig.anonKey(from: ["SUPABASE_ANON_KEY": ""]))
    }
}
