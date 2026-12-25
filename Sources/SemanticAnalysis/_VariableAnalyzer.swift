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
    
    @inlinable
    internal init(for declaration: SyntacticDeclaration, in container: _Container) throws(SemanticAnalysisError) {
        guard case let .variable(name, isExternal, _, initialValue) = declaration.kind else {
            preconditionFailure("The declaration is not a variable")
        }
        if let syntacticContainer = container.syntacticDeclaration {
            guard !isExternal else {
                throw .externalMemberDeclaration(at: declaration.location)
            }
            if case .protocol = syntacticContainer.kind, initialValue != nil {
                throw .initialValueDeclaredInProtocol(at: declaration.location)
            }
            if syntacticContainer.accessLevel == .private, declaration.accessLevel == .public {
                throw switch syntacticContainer.kind {
                case .protocol:
                    .publicMemberDeclaredInPrivateProtocol(at: declaration.location)
                case .structure:
                    .publicMemberDeclaredInPrivateStructure(at: declaration.location)
                default:
                    preconditionFailure("The variable is not declared in a protocol or structure")
                }
            }
        } else if !isExternal, initialValue == nil {
            throw .nonExternalVariableWithNoInitialValue(named: name, at: declaration.location)
        }
        self._syntacticVariable = declaration
        self._container = container
    }
    
    @inlinable
    internal convenience init(
        for declaration: SyntacticDeclaration,
        in moduleAnalyzer: _ModuleAnalyzer
    ) throws(SemanticAnalysisError) {
        try self.init(for: declaration, in: _Container(moduleAnalyzer))
    }
    
    @inlinable
    internal func declareSemanticVariable() throws(SemanticAnalysisError) {
        guard case let .variable(name, isExternal, type, _) = _syntacticVariable.kind else {
            preconditionFailure("The declaration is not a variable")
        }
        precondition(_semanticVariable == nil, "The variable \"\(name)\" is already declared")
        _semanticVariable = SemanticVariable(
            name,
            accessLevel: _syntacticVariable.accessLevel,
            isExternal: isExternal,
            type: <#T##SemanticType#>,
            at: _syntacticVariable.location
        )
    }
    
    @inlinable
    internal func defineSemanticVariable() throws(SemanticAnalysisError) {
        guard case let .variable(name, _, _, initialValue) = _syntacticVariable.kind else {
            preconditionFailure("The declaration is not a variable")
        }
        if _semanticVariable == nil {
            try declareSemanticVariable()
        }
        if let initialValue {
            precondition(
                _semanticVariable.unsafelyUnwrapped.initialValue == nil,
                "The variable \"\(name)\" is already defined"
            )
        }
    }
    
    @inlinable
    internal var semanticVariable: SemanticVariable? { _semanticVariable }
}
