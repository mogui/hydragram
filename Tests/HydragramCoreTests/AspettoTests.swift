import HydragramCore
import XCTest

final class AspettoTests: XCTestCase {
    func testByDefaultTheAppFollowsTheSystem() {
        XCTAssertEqual(PreferenzaAspetto(store: InMemoryStore()).scelta, .sistema)
    }

    func testTheGlobalChoiceIsRemembered() {
        let store = InMemoryStore()
        PreferenzaAspetto(store: store).scelta = .scuro
        XCTAssertEqual(PreferenzaAspetto(store: store).scelta, .scuro)
    }

    func testChoosingSistemaAgainFollowsTheSystem() {
        let store = InMemoryStore()
        let preferenza = PreferenzaAspetto(store: store)
        preferenza.scelta = .chiaro
        preferenza.scelta = .sistema
        XCTAssertEqual(PreferenzaAspetto(store: store).scelta, .sistema)
    }
}
