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
    internal func defineSemanticVariable() throws(SemanticAnalysisError) {
        guard case let .variable(name, isExternal, type, initialValue) = _syntacticVariable.kind else {
            preconditionFailure("The declaration is not a variable")
        }
        precondition(_semanticVariable == nil, "The variable \"\(name)\" is already defined")
        guard !_isDefiningVariable else {
            throw .circularInitialValue(at: initialValue?.location)
        }
        _isDefiningVariable = true
        defer {
            _isDefiningVariable = false
        }
        let semanticType = try _container.moduleAnalyzer._semanticType(for: type)
        let semanticInitialValue = if let initialValue {
            try _container.moduleAnalyzer._semanticExpression(for: initialValue)
        } else { nil as SemanticExpression? }
        _semanticVariable = SemanticVariable(
            name,
            accessLevel: _syntacticVariable.accessLevel,
            isExternal: isExternal,
            type: semanticType,
            initialValue: semanticInitialValue,
            at: _syntacticVariable.location
        )
    }
}
