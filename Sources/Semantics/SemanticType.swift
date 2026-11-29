import Tokens
import Syntax

public struct SemanticType {
    
    public enum Kind: Hashable {
        case `protocol`(Weak<SemanticProtocol>)
        case structure(Weak<SemanticStructure>)
        case integerPrimitive(bitWidth: BitWidth)
        case bytePrimitive(bitWidth: BitWidth)
    }
    
    public let kind: Kind
    
    public let location: SourceLocation?
    
    @inlinable
    internal init(_kind: Kind, at location: SourceLocation?) {
        self.kind = _kind
        self.location = location
    }
    
    @inlinable
    public static func `protocol`(_ protocol: SemanticProtocol, at location: SourceLocation? = nil) -> SemanticType {
        SemanticType(_kind: .protocol(Weak(`protocol`)), at: location)
    }
    
    @inlinable
    public static func structure(_ structure: SemanticStructure, at location: SourceLocation? = nil) -> SemanticType {
        SemanticType(_kind: .structure(Weak(structure)), at: location)
    }
    
    @inlinable
    public static func integerPrimitive(bitWidth: BitWidth, at location: SourceLocation? = nil) -> SemanticType {
        SemanticType(_kind: .integerPrimitive(bitWidth: bitWidth), at: location)
    }
    
    @inlinable
    public static func bytePrimitive(bitWidth: BitWidth, at location: SourceLocation? = nil) -> SemanticType {
        SemanticType(_kind: .bytePrimitive(bitWidth: bitWidth), at: location)
    }
}

extension SemanticType: Equatable {
    
    @inlinable
    public static func == (lhs: SemanticType, rhs: SemanticType) -> Bool { lhs.kind == rhs.kind }
}

extension SemanticType: Hashable {
    
    @inlinable
    public func hash(into hasher: inout Hasher) {
        hasher.combine(kind)
    }
}
