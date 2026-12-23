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
    internal func declareSemanticProperty() throws(SemanticAnalysisError) {
        switch self {
        case let .constantAnalyzer(constantAnalyzer):
            try constantAnalyzer.declareSemanticConstant()
        case let .variableAnalyzer(variableAnalyzer):
            try variableAnalyzer.declareSemanticVariable()
        }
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
    internal var accessLevel: AccessLevel {
        switch self {
        case let .constantAnalyzer(constantAnalyzer):
            constantAnalyzer._syntacticConstant.accessLevel
        case let .variableAnalyzer(variableAnalyzer):
            variableAnalyzer._syntacticVariable.accessLevel
        }
    }
    
    @inlinable
    internal var moduleAnalyzer: _ModuleAnalyzer {
        switch self {
        case let .constantAnalyzer(constantAnalyzer):
            constantAnalyzer._container.moduleAnalyzer
        case let .variableAnalyzer(variableAnalyzer):
            variableAnalyzer._container.moduleAnalyzer
        }
    }
    
    @inlinable
    internal var semanticProperty: SemanticProperty? {
        switch self {
        case let .constantAnalyzer(constantAnalyzer):
            constantAnalyzer.semanticConstant.map(SemanticProperty.constant)
        case let .variableAnalyzer(variableAnalyzer):
            variableAnalyzer.semanticVariable.map(SemanticProperty.variable)
        }
    }
}
