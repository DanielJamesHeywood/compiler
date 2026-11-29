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
    internal func defineSemanticConstant() throws(SemanticAnalysisError) {
        guard case let .constant(name, isExternal, type, initialValue) = _syntacticConstant.kind else {
            preconditionFailure("The declaration is not a constant")
        }
        precondition(_semanticConstant == nil, "The constant \"\(name)\" is already defined")
        guard !_isDefiningConstant else {
            throw .circularInitialValue(at: initialValue?.location)
        }
        _isDefiningConstant = true
        defer {
            _isDefiningConstant = false
        }
        let semanticType = try _container.moduleAnalyzer._semanticType(for: type)
        let semanticInitialValue = if let initialValue {
            try _container.moduleAnalyzer._semanticExpression(for: initialValue)
        } else { nil as SemanticExpression? }
        _semanticConstant = SemanticConstant(
            name,
            accessLevel: _syntacticConstant.accessLevel,
            isExternal: isExternal,
            type: semanticType,
            initialValue: semanticInitialValue,
            at: _syntacticConstant.location
        )
    }
}
