import XCTest

final class ContractTests: XCTestCase {
    private func fixture(_ name: String) throws -> Data {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: name, withExtension: "json"))
        return try Data(contentsOf: url)
    }

    func testList() throws {
        let cameras = try Contract.cameras(from: fixture("list"))
        XCTAssertEqual(cameras.map(\.name), ["front-door", "garden"])
        XCTAssertEqual(cameras[0].hasUid, true)
    }

    func testStatusWithOfflineCamera() throws {
        let statuses = try Contract.statuses(from: fixture("status"))
        XCTAssertEqual(statuses.count, 2)
        XCTAssertTrue(statuses[0].online)
        XCTAssertFalse(statuses[1].online)
        XCTAssertEqual(statuses[1].error, "Remote connection timed out")
        XCTAssertNil(statuses[1].time)
    }

    func testSnapSuccessAndError() throws {
        XCTAssertEqual(try Contract.snap(from: fixture("snap_ok")).bytes, 120345)
        XCTAssertEqual(try Contract.snap(from: fixture("snap_err")).error, "Remote connection timed out")
    }
}
