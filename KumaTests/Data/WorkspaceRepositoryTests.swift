import XCTest
import GRDB
@testable import Kuma

final class WorkspaceRepositoryTests: XCTestCase {
    var dbQueue: DatabaseQueue!
    var repository: WorkspaceRepository!
    
    override func setUpWithError() throws {
        try super.setUpWithError()
        dbQueue = try DatabaseManager(inMemory: true).dbQueue
        repository = WorkspaceRepository(dbQueue: dbQueue)
    }
    
    override func tearDownWithError() throws {
        dbQueue = nil
        repository = nil
        try super.tearDownWithError()
    }
    
    func testInsertFetchAndUpdateWorkspace() async throws {
        let wsID = UUID()
        let now = Date()
        let workspace = Workspace(id: wsID, name: "Personal Space", imagePath: nil, createdAt: now, updatedAt: now)
        
        try await repository.insert(workspace)
        
        var fetched = try await repository.fetch(id: wsID)
        XCTAssertNotNil(fetched)
        XCTAssertEqual(fetched?.name, "Personal Space")
        
        fetched?.name = "Work Space"
        if let updatedWs = fetched {
            try await repository.update(updatedWs)
        }
        
        let reFetched = try await repository.fetch(id: wsID)
        XCTAssertEqual(reFetched?.name, "Work Space")
        
        try await repository.delete(id: wsID)
        let deleted = try await repository.fetch(id: wsID)
        XCTAssertNil(deleted)
    }
}
