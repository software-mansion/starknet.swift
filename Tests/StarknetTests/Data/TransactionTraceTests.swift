@testable import Starknet
import XCTest

final class TransactionTraceTests: XCTestCase {
    private static let executionResources = """
    {
        "l1_gas": 1,
        "l1_data_gas": 2,
        "l2_gas": 3
    }
    """

    private static let functionInvocation = """
    {
        "contract_address": "0x111",
        "entry_point_selector": "0x222",
        "calldata": ["0x1"],
        "caller_address": "0x0",
        "class_hash": "0x333",
        "entry_point_type": "EXTERNAL",
        "call_type": "CALL",
        "result": [],
        "calls": [],
        "events": [],
        "messages": [],
        "execution_resources": {
            "l1_gas": 1,
            "l2_gas": 3
        },
        "is_reverted": false
    }
    """

    private static let stateDiff = """
    {
        "storage_diffs": [],
        "deprecated_declared_classes": [],
        "declared_classes": [
            {
                "class_hash": "0x333",
                "compiled_class_hash": "0x444"
            }
        ],
        "deployed_contracts": [],
        "replaced_classes": [],
        "nonces": []
    }
    """

    private static let declareTrace = """
    {
        "type": "DECLARE",
        "execution_resources": \(executionResources)
    }
    """

    private static let declareTraceWithAllFields = """
    {
        "type": "DECLARE",
        "validate_invocation": \(functionInvocation),
        "fee_transfer_invocation": \(functionInvocation),
        "state_diff": \(stateDiff),
        "execution_resources": \(executionResources)
    }
    """

    private static let l1HandlerTrace = """
    {
        "type": "L1_HANDLER",
        "function_invocation": \(functionInvocation),
        "execution_resources": \(executionResources)
    }
    """

    private static let revertedL1HandlerTrace = """
    {
        "type": "L1_HANDLER",
        "function_invocation": {
            "revert_reason": "Example revert reason"
        },
        "execution_resources": \(executionResources)
    }
    """

    private static let invokeTrace = """
    {
        "type": "INVOKE",
        "execute_invocation": \(functionInvocation),
        "execution_resources": \(executionResources)
    }
    """

    private static let revertedInvokeTrace = """
    {
        "type": "INVOKE",
        "execute_invocation": {
            "revert_reason": "Example revert reason"
        },
        "execution_resources": \(executionResources)
    }
    """

    private static let deployAccountTrace = """
    {
        "type": "DEPLOY_ACCOUNT",
        "constructor_invocation": \(functionInvocation),
        "execution_resources": \(executionResources)
    }
    """

    private func decodeBlockTraces(_ traces: [String]) throws -> [any StarknetTransactionTrace] {
        let result = traces.map { #"{"transaction_hash": "0x123", "trace_root": \#($0)}"# }.joined(separator: ",")
        let json = """
        {
            "id": 0,
            "jsonrpc": "2.0",
            "result": [\(result)]
        }
        """.data(using: .utf8)!

        let response = try JSONDecoder().decode(JsonRpcResponse<StarknetTraceBlockTransactionsResult>.self, from: json)
        guard case let .traces(blockTraces) = response.result else {
            XCTFail("Expected traces without initial reads")
            return []
        }
        return blockTraces.map(\.traceRoot)
    }

    func testDeclareTraceWithOnlyRequiredFields() throws {
        let traces = try decodeBlockTraces([Self.declareTrace])
        let trace = try XCTUnwrap(traces.first as? StarknetDeclareTransactionTrace)

        XCTAssertEqual(trace.type, .declare)
        XCTAssertNil(trace.validateInvocation)
        XCTAssertNil(trace.feeTransferInvocation)
        XCTAssertNil(trace.stateDiff)
        XCTAssertEqual(trace.executionResources.l1Gas, 1)
        XCTAssertEqual(trace.executionResources.l1DataGas, 2)
        XCTAssertEqual(trace.executionResources.l2Gas, 3)
    }

    func testDeclareTraceWithAllFields() throws {
        let traces = try decodeBlockTraces([Self.declareTraceWithAllFields])
        let trace = try XCTUnwrap(traces.first as? StarknetDeclareTransactionTrace)

        XCTAssertEqual(trace.validateInvocation?.contractAddress, Felt(0x111))
        XCTAssertEqual(trace.feeTransferInvocation?.classHash, Felt(0x333))
        XCTAssertEqual(trace.stateDiff?.declaredClasses.count, 1)
    }

    func testL1HandlerTrace() throws {
        let traces = try decodeBlockTraces([Self.l1HandlerTrace])
        let trace = try XCTUnwrap(traces.first as? StarknetL1HandlerTransactionTrace)

        XCTAssertEqual(trace.type, .l1Handler)
        XCTAssertEqual(trace.functionInvocation.contractAddress, Felt(0x111))
    }

    func testRevertedL1HandlerTrace() throws {
        let traces = try decodeBlockTraces([Self.revertedL1HandlerTrace])
        let trace = try XCTUnwrap(traces.first as? StarknetRevertedL1HandlerTransactionTrace)

        XCTAssertEqual(trace.type, .l1Handler)
        XCTAssertEqual(trace.functionInvocation.revertReason, "Example revert reason")
        XCTAssertNil(trace.stateDiff)
        XCTAssertEqual(trace.executionResources.l2Gas, 3)
    }

    func testBlockWithMixedTraces() throws {
        let traces = try decodeBlockTraces([
            Self.invokeTrace,
            Self.revertedInvokeTrace,
            Self.declareTrace,
            Self.deployAccountTrace,
            Self.l1HandlerTrace,
            Self.revertedL1HandlerTrace,
        ])

        XCTAssertEqual(traces.count, 6)
        XCTAssertTrue(traces[0] is StarknetInvokeTransactionTrace)
        XCTAssertTrue(traces[1] is StarknetRevertedInvokeTransactionTrace)
        XCTAssertTrue(traces[2] is StarknetDeclareTransactionTrace)
        XCTAssertTrue(traces[3] is StarknetDeployAccountTransactionTrace)
        XCTAssertTrue(traces[4] is StarknetL1HandlerTransactionTrace)
        XCTAssertTrue(traces[5] is StarknetRevertedL1HandlerTransactionTrace)
    }
}
