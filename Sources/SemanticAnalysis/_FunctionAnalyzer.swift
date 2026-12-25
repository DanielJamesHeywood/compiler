import Tokens
import Syntax
import Semantics

@usableFromInline
internal final class _FunctionAnalyzer {
    
    @usableFromInline
    internal let _syntacticFunction: SyntacticDeclaration
    
    @usableFromInline
    internal let _container: _Container
    
    @usableFromInline
    internal var _semanticFunction: SemanticFunction?
    
    @inlinable
    internal init(for declaration: SyntacticDeclaration, in container: _Container) throws(SemanticAnalysisError) {
        guard case let .function(name, isExternal, _, _, body) = declaration.kind else {
            preconditionFailure("The declaration is not a function")
        }
        if let syntacticContainer = container.syntacticDeclaration {
            guard !isExternal else {
                throw .externalMemberDeclaration(at: declaration.location)
            }
            if syntacticContainer.accessLevel == .private, declaration.accessLevel == .public {
                throw switch syntacticContainer.kind {
                case .protocol:
                    .publicMemberDeclaredInPrivateProtocol(at: declaration.location)
                case .structure:
                    .publicMemberDeclaredInPrivateStructure(at: declaration.location)
                default:
                    preconditionFailure("The function is not declared in a protocol or structure")
                }
            }
            if case .structure = syntacticContainer.kind, body == nil {
                throw .functionWithNoBodyInStructure(named: name, at: declaration.location)
            }
        } else if !isExternal, body == nil {
            throw .nonExternalFunctionWithNoBody(named: name, at: declaration.location)
        }
        self._syntacticFunction = declaration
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
    internal convenience init(
        for declaration: SyntacticDeclaration,
        in protocolAnalyzer: _ProtocolAnalyzer
    ) throws(SemanticAnalysisError) {
        try self.init(for: declaration, in: _Container(protocolAnalyzer))
    }
    
    @inlinable
    internal convenience init(
        for declaration: SyntacticDeclaration,
        in structureAnalyzer: _StructureAnalyzer
    ) throws(SemanticAnalysisError) {
        try self.init(for: declaration, in: _Container(structureAnalyzer))
    }
    
    @inlinable
    internal func declareSemanticFunction() throws(SemanticAnalysisError) {
        guard case let .function(name, isExternal, parameters, returnType, _) = _syntacticFunction.kind else {
            preconditionFailure("The declaration is not a function")
        }
        precondition(_semanticFunction == nil, "The function \"\(name)\" is already declared")
        _semanticFunction = SemanticFunction(
            name,
            accessLevel: _syntacticFunction.accessLevel,
            isExternal: isExternal,
            parameters: <#T##[SemanticParameter]#>,
            returnType: <#T##SemanticType#>,
            at: _syntacticFunction.location
        )
    }
    
    @inlinable
    internal func defineSemanticFunction() throws(SemanticAnalysisError) {
        guard case let .function(name, _, parameters, _, body) = _syntacticFunction.kind else {
            preconditionFailure("The declaration is not a function")
        }
        if _semanticFunction == nil {
            try declareSemanticFunction()
        }
        if let body {
            precondition(_semanticFunction.unsafelyUnwrapped.body == nil, "The function \"\(name)\" is already defined")
        }
    }
    
    @inlinable
    internal var semanticFunction: SemanticFunction? { _semanticFunction }
}
