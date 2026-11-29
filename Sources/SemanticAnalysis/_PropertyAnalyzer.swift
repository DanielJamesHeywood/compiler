import Syntax
import Semantics

@usableFromInline
internal enum _PropertyAnalyzer {
    case constantAnalyzer(_ConstantAnalyzer)
    case variableAnalyzer(_VariableAnalyzer)
}

extension _PropertyAnalyzer {
    
    @inlinable
    internal init(for declaration: SyntacticDeclaration, in container: _Container) throws(SemanticAnalysisError) {
        self = switch declaration.kind {
        case .constant:
            .constantAnalyzer(try _ConstantAnalyzer(for: declaration, in: container))
        case .variable:
            .variableAnalyzer(try _VariableAnalyzer(for: declaration, in: container))
        default:
            preconditionFailure("The declaration is not a property")
        }
    }
    
    @inlinable
    internal init(
        for declaration: SyntacticDeclaration,
        in protocolAnalyzer: _ProtocolAnalyzer
    ) throws(SemanticAnalysisError) {
        try self.init(for: declaration, in: _Container(protocolAnalyzer))
    }
    
    @inlinable
    internal init(
        for declaration: SyntacticDeclaration,
        in structureAnalyzer: _StructureAnalyzer
    ) throws(SemanticAnalysisError) {
        try self.init(for: declaration, in: _Container(structureAnalyzer))
    }
    
    @inlinable
    internal func defineSemanticProperty() throws(SemanticAnalysisError) {
        switch self {
        case let .constantAnalyzer(constantAnalyzer):
            try constantAnalyzer.defineSemanticConstant()
        case let .variableAnalyzer(variableAnalyzer):
            try variableAnalyzer.defineSemanticVariable()
        }
    }
    
    @inlinable
    internal var _semanticProperty: SemanticProperty? {
        switch self {
        case let .constantAnalyzer(constantAnalyzer):
            guard let constant = constantAnalyzer._semanticConstant else {
                return nil
            }
            return .constant(constant)
        case let .variableAnalyzer(variableAnalyzer):
            guard let variable = variableAnalyzer._semanticVariable else {
                return nil
            }
            return .variable(variable)
        }
    }
}
