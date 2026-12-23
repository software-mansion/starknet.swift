import Foundation

public enum StarknetEventAddressFilter: Encodable, Equatable {
    case single(Felt)
    case multiple([Felt])

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case let .single(address):
            try container.encode(address)
        case let .multiple(addresses):
            try container.encode(addresses)
        }
    }
}

public struct StarknetGetEventsFilter: Encodable {
    public let fromBlockId: StarknetBlockId?
    public let toBlockId: StarknetBlockId?
    public let address: StarknetEventAddressFilter?
    public let keys: [[Felt]]?
    public let chunkSize: UInt64
    public let continuationToken: String?

    public init(fromBlockId: StarknetBlockId? = StarknetBlockId.tag(.preConfirmed), toBlockId: StarknetBlockId? = StarknetBlockId.tag(.preConfirmed), address: Felt? = nil, keys: [[Felt]]? = nil, chunkSize: UInt64 = 50, continuationToken: String? = nil) {
        self.fromBlockId = fromBlockId
        self.toBlockId = toBlockId
        self.address = address.map { .single($0) }
        self.keys = keys
        self.chunkSize = chunkSize
        self.continuationToken = continuationToken
    }

    public init(fromBlockId: StarknetBlockId? = StarknetBlockId.tag(.preConfirmed), toBlockId: StarknetBlockId? = StarknetBlockId.tag(.preConfirmed), addresses: [Felt], keys: [[Felt]]? = nil, chunkSize: UInt64 = 50, continuationToken: String? = nil) {
        self.fromBlockId = fromBlockId
        self.toBlockId = toBlockId
        self.address = .multiple(addresses)
        self.keys = keys
        self.chunkSize = chunkSize
        self.continuationToken = continuationToken
    }

    enum CodingKeys: String, CodingKey {
        case fromBlockId = "from_block"
        case toBlockId = "to_block"
        case chunkSize = "chunk_size"
        case continuationToken = "continuation_token"
        case keys
        case address
    }
}

public struct StarknetEmittedEvent: Decodable, Equatable {
    public let address: Felt
    public let keys: [Felt]
    public let data: [Felt]
    public let blockHash: Felt?
    public let blockNumber: UInt64?
    public let transactionHash: Felt
    public let transactionIndex: UInt64
    public let eventIndex: UInt64

    enum CodingKeys: String, CodingKey {
        case blockHash = "block_hash"
        case blockNumber = "block_number"
        case transactionHash = "transaction_hash"
        case transactionIndex = "transaction_index"
        case eventIndex = "event_index"
        case address = "from_address"
        case keys
        case data
    }
}

public struct StarknetEvent: Decodable, Equatable {
    public let address: Felt
    public let keys: [Felt]
    public let data: [Felt]

    enum CodingKeys: String, CodingKey {
        case address = "from_address"
        case keys
        case data
    }
}

public struct StarknetEventContent: Decodable, Equatable {
    public let keys: [Felt]
    public let data: [Felt]

    enum CodingKeys: String, CodingKey {
        case keys
        case data
    }
}

public struct StarknetOrderedEvent: Decodable, Equatable {
    public let order: Int
    public let keys: [Felt]
    public let data: [Felt]

    enum CodingKeys: String, CodingKey {
        case order
        case keys
        case data
    }
}
