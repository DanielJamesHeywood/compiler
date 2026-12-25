import Tokens
import Syntax
import Semantics

@usableFromInline
internal final class _ConstantAnalyzer {
    
    @usableFromInline
    internal let _syntacticConstant: SyntacticDeclaration
    
    @usableFromInline
    internal let _container: _Container
    
    @usableFromInline
    internal var _semanticConstant: SemanticConstant?
    
    @inlinable
    internal init(for declaration: SyntacticDeclaration, in container: _Container) throws(SemanticAnalysisError) {
        guard case let .constant(name, isExternal, _, initialValue) = declaration.kind else {
            preconditionFailure("The declaration is not a constant")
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
                    preconditionFailure("The constant is not declared in a protocol or structure")
                }
            }
        } else if !isExternal, initialValue == nil {
            throw .nonExternalConstantWithNoInitialValue(named: name, at: declaration.location)
        }
        self._syntacticConstant = declaration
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
    internal func declareSemanticConstant() throws(SemanticAnalysisError) {
        guard case let .constant(name, isExternal, type, _) = _syntacticConstant.kind else {
            preconditionFailure("The declaration is not a constant")
        }
        precondition(_semanticConstant == nil, "The constant \"\(name)\" is already declared")
        _semanticConstant = SemanticConstant(
            name,
            accessLevel: _syntacticConstant.accessLevel,
            isExternal: isExternal,
            type: <#T##SemanticType#>,
            at: _syntacticConstant.location
        )
    }
    
    @inlinable
    internal func defineSemanticConstant() throws(SemanticAnalysisError) {
        guard case let .constant(name, _, _, initialValue) = _syntacticConstant.kind else {
            preconditionFailure("The declaration is not a constant")
        }
        if _semanticConstant == nil {
            try declareSemanticConstant()
        }
        if let initialValue {
            precondition(
                _semanticConstant.unsafelyUnwrapped.initialValue == nil,
                "The constant \"\(name)\" is already defined"
            )
        }
    }
    
    @inlinable
    internal var semanticConstant: SemanticConstant? { _semanticConstant }
}
