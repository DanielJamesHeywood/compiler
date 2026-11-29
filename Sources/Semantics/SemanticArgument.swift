import Tokens

public struct SemanticArgument {
    
    public let value: SemanticExpression
    
    public let label: Identifier?
    
    public let location: SourceLocation?
    
    @inlinable
    public init(_ value: SemanticExpression, label: Identifier?, at location: SourceLocation?) {
        self.label = label
        self.value = value
        self.location = location
    }
}

extension SemanticArgument: Equatable {
    
    @inlinable
    public static func == (lhs: SemanticArgument, rhs: SemanticArgument) -> Bool {
        lhs.value == rhs.value && lhs.label == rhs.label
    }
}

extension SemanticArgument: Hashable {
    
    @inlinable
    public func hash(into hasher: inout Hasher) {
        hasher.combine(value)
        hasher.combine(label)
    }
}
