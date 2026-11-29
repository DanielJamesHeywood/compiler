public struct SemanticInitializerSet {
    
    @usableFromInline
    internal let _initializers: [Weak<SemanticInitializer>]
    
    @inlinable
    public init(_ initializers: [SemanticInitializer]) {
        precondition(!initializers.isEmpty, "Expected at least 1 initializer, but got 0")
        precondition(Set(initializers).count == initializers.count, "The initializers are not unique")
        self._initializers = initializers.map { initializer in Weak(initializer) }
    }
}

extension SemanticInitializerSet: Equatable {
    
    @inlinable
    public static func == (lhs: SemanticInitializerSet, rhs: SemanticInitializerSet) -> Bool {
        Set(lhs._initializers) == Set(rhs._initializers)
    }
}

extension SemanticInitializerSet: Hashable {
    
    @inlinable
    public func hash(into hasher: inout Hasher) {
        hasher.combine(Set(_initializers))
    }
}

extension SemanticInitializerSet: RandomAccessCollection {
    
    @inlinable
    public var startIndex: Int { _initializers.startIndex }
    
    @inlinable
    public var endIndex: Int { _initializers.endIndex }
    
    @inlinable
    public subscript(index: Int) -> SemanticInitializer {
        guard let initializer = _initializers[index].object else {
            preconditionFailure("The initializer has been deallocated")
        }
        return initializer
    }
    
    @inlinable
    public func index(after index: Int) -> Index { index + 1 }
    
    @inlinable
    public func index(before index: Int) -> Index { index - 1 }
}

extension SemanticInitializerSet: CustomReflectable {
    
    @inlinable
    public var customMirror: Mirror { Mirror(self, children: ["initializers": _initializers], displayStyle: .struct) }
}
