import Testing
import KeptCore

@Suite("KeptFont")
struct KeptFontTests {
    @Test("register() is safe to call repeatedly")
    func registerIdempotent() {
        KeptFont.register()
        KeptFont.register()
        KeptFont.register()
    }
}
