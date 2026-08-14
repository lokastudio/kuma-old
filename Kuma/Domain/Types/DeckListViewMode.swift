import SwiftUI

enum DeckListViewMode: String, CaseIterable, Identifiable {
    case card
    case table
    var id: String { self.rawValue }
}
