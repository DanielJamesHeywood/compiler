import Tokens
import Syntax
import Semantics

@usableFromInline
internal final class _VariableAnalyzer {
    
    @usableFromInline
    internal let _syntacticVariable: SyntacticDeclaration
    
    @usableFromInline
    internal let _container: _Container
    
    @usableFromInline
    internal var _semanticVariable: SemanticVariable?
    
    @usableFromInline
    internal var _isDefiningVariable = false
    
    @inlinable
    internal init(
        for syntacticVariable: SyntacticDeclaration,
        in container: _Container
    ) throws(SemanticAnalysisError) {
        guard case let .variable(name, isExternal, _, initialValue) = syntacticVariable.kind else {
            preconditionFailure("The declaration is not a variable")
        }
        if let syntacticContainer = container.syntacticDeclaration {
            guard !isExternal else {
                throw .externalMemberDeclaration(at: syntacticVariable.location)
            }
            if syntacticContainer.accessLevel == .private, syntacticVariable.accessLevel == .public {
                throw switch syntacticContainer.kind {
                case .protocol:
                    .publicMemberDeclaredInPrivateProtocol(at: syntacticVariable.location)
                case .structure:
                    .publicMemberDeclaredInPrivateStructure(at: syntacticVariable.location)
                default:
                    preconditionFailure("The variable is not declared in a protocol or structure")
                }
            }
        } else if !isExternal, initialValue == nil {
            throw .nonExternalVariableWithNoInitialValue(named: name, at: syntacticVariable.location)
        }
        self._syntacticVariable = syntacticVariable
        self._container = container
    }
    
    @inlinable
    internal convenience init(
        for syntacticVariable: SyntacticDeclaration,
        in moduleAnalyzer: _ModuleAnalyzer
    ) throws(SemanticAnalysisError) {
        try self.init(for: syntacticVariable, in: _Container(moduleAnalyzer))
    }
    
    @inlinable
    internal func defineSemanticVariable() throws(SemanticAnalysisError) {
        guard case let .variable(name, isExternal, syntacticType, _) = _syntacticVariable.kind else {
            preconditionFailure("The declaration is not a variable")
        }
        precondition(_semanticVariable == nil, "The variable \"\(name)\" is already defined")
        guard !_isDefiningVariable else {
            throw <#T##SemanticAnalysisError#>
        }
        _isDefiningVariable = true
        defer {
            _isDefiningVariable = false
        }
        _semanticVariable = SemanticVariable(
            name,
            accessLevel: _syntacticVariable.accessLevel,
            isExternal: isExternal,
            type: try _container._moduleAnalyzer._semanticType(for: syntacticType),
            initialValue: <#T##SemanticExpression?#>,
            at: _syntacticVariable.location
        )
    }
}
