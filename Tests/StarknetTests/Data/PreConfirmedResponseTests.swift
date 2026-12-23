@testable import Starknet
import XCTest

final class PreConfirmedResponseTests: XCTestCase {
    private static let stateDiff = """
    {
        "storage_diffs": [],
        "deprecated_declared_classes": [],
        "declared_classes": [],
        "deployed_contracts": [],
        "replaced_classes": [],
        "nonces": [
            {
                "contract_address": "0x111",
                "nonce": "0x2"
            }
        ]
    }
    """

    func testGetEventsResponseWithPreConfirmedEvents() throws {
        let json = """
        {
            "id": 0,
            "jsonrpc": "2.0",
            "result": {
                "events": [
                    {
                        "from_address": "0x111",
                        "keys": ["0x1"],
                        "data": ["0x2", "0x3"],
                        "transaction_hash": "0x123",
                        "transaction_index": 4,
                        "event_index": 5
                    },
                    {
                        "from_address": "0x111",
                        "keys": ["0x1"],
                        "data": [],
                        "block_number": 100,
                        "transaction_hash": "0x123",
                        "transaction_index": 4,
                        "event_index": 6
                    }
                ]
            }
        }
        """.data(using: .utf8)!

        let response = try JSONDecoder().decode(JsonRpcResponse<StarknetGetEventsResponse>.self, from: json)
        let events = try XCTUnwrap(response.result?.events)

        XCTAssertEqual(events.count, 2)

        XCTAssertNil(events[0].blockHash)
        XCTAssertNil(events[0].blockNumber)
        XCTAssertEqual(events[0].address, Felt(0x111))
        XCTAssertEqual(events[0].keys, [Felt(1)])
        XCTAssertEqual(events[0].data, [Felt(2), Felt(3)])
        XCTAssertEqual(events[0].transactionHash, Felt(0x123))
        XCTAssertEqual(events[0].transactionIndex, 4)
        XCTAssertEqual(events[0].eventIndex, 5)

        XCTAssertNil(events[1].blockHash)
        XCTAssertEqual(events[1].blockNumber, 100)
        XCTAssertEqual(events[1].eventIndex, 6)
    }

    func testGetEventsResponseWithAcceptedEvent() throws {
        let json = """
        {
            "id": 0,
            "jsonrpc": "2.0",
            "result": {
                "events": [
                    {
                        "from_address": "0x111",
                        "keys": ["0x1"],
                        "data": [],
                        "block_hash": "0xabc",
                        "block_number": 100,
                        "transaction_hash": "0x123",
                        "transaction_index": 4,
                        "event_index": 5
                    }
                ]
            }
        }
        """.data(using: .utf8)!

        let response = try JSONDecoder().decode(JsonRpcResponse<StarknetGetEventsResponse>.self, from: json)
        let events = try XCTUnwrap(response.result?.events)

        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events[0].blockHash, Felt(0xABC))
        XCTAssertEqual(events[0].blockNumber, 100)
    }

    func testPreConfirmedStateUpdateWithoutOldRoot() throws {
        let json = """
        {
            "id": 0,
            "jsonrpc": "2.0",
            "result": {
                "state_diff": \(Self.stateDiff)
            }
        }
        """.data(using: .utf8)!

        let response = try JSONDecoder().decode(JsonRpcResponse<StarknetStateUpdateWrapper>.self, from: json)

        guard case let .preConfirmed(stateUpdate) = response.result else {
            return XCTFail("Expected a pre-confirmed state update")
        }
        XCTAssertNil(stateUpdate.oldRoot)
        XCTAssertEqual(stateUpdate.stateDiff.nonces.count, 1)
    }

    func testPreConfirmedStateUpdateWithOldRoot() throws {
        let json = """
        {
            "id": 0,
            "jsonrpc": "2.0",
            "result": {
                "old_root": "0xabc",
                "state_diff": \(Self.stateDiff)
            }
        }
        """.data(using: .utf8)!

        let response = try JSONDecoder().decode(JsonRpcResponse<StarknetStateUpdateWrapper>.self, from: json)

        guard case let .preConfirmed(stateUpdate) = response.result else {
            return XCTFail("Expected a pre-confirmed state update")
        }
        XCTAssertEqual(stateUpdate.oldRoot, Felt(0xABC))
        XCTAssertEqual(stateUpdate.stateDiff.nonces.count, 1)
    }
}
