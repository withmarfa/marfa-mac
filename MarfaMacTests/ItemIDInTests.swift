import Marfa
@testable import MarfaMac

// Marfa's package also exports an `ItemID`, so a test file that imports both modules names the app's one through this.
typealias ItemID = MarfaMac.ItemID
