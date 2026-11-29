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
    
    @usableFromInline
    internal var _isDefiningConstant = false
    
    @inlinable
    internal init(
        for syntacticConstant: SyntacticDeclaration,
        in container: _Container
    ) throws(SemanticAnalysisError) {
        guard case let .constant(name, isExternal, _, initialValue) = syntacticConstant.kind else {
            preconditionFailure("The declaration is not a constant")
        }
        if let syntacticContainer = container.syntacticDeclaration {
            guard !isExternal else {
                throw .externalMemberDeclaration(at: syntacticConstant.location)
            }
            if syntacticContainer.accessLevel == .private, syntacticConstant.accessLevel == .public {
                throw switch syntacticContainer.kind {
                case .protocol:
                    .publicMemberDeclaredInPrivateProtocol(at: syntacticConstant.location)
                case .structure:
                    .publicMemberDeclaredInPrivateStructure(at: syntacticConstant.location)
                default:
                    preconditionFailure("The constant is not declared in a protocol or structure")
                }
            }
        } else if !isExternal, initialValue == nil {
            throw .nonExternalConstantWithNoInitialValue(named: name, at: syntacticConstant.location)
        }
        self._syntacticConstant = syntacticConstant
        self._container = container
    }
    
    @inlinable
    internal convenience init(
        for syntacticConstant: SyntacticDeclaration,
        in moduleAnalyzer: _ModuleAnalyzer
    ) throws(SemanticAnalysisError) {
        try self.init(for: syntacticConstant, in: _Container(moduleAnalyzer))
    }
    
    @inlinable
    internal func defineSemanticConstant() throws(SemanticAnalysisError) {
        guard case let .constant(name, isExternal, syntacticType, _) = _syntacticConstant.kind else {
            preconditionFailure("The declaration is not a constant")
        }
        precondition(_semanticConstant == nil, "The constant \"\(name)\" is already defined")
        guard !_isDefiningConstant else {
            throw <#T##SemanticAnalysisError#>
        }
        _isDefiningConstant = true
        defer {
            _isDefiningConstant = false
        }
        _semanticConstant = SemanticConstant(
            name,
            accessLevel: _syntacticConstant.accessLevel,
            isExternal: isExternal,
            type: try _container._moduleAnalyzer._semanticType(for: syntacticType),
            initialValue: <#T##SemanticExpression?#>,
            at: _syntacticConstant.location
        )
    }
}
