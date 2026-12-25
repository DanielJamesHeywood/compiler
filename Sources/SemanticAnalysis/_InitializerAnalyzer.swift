import Syntax
import Semantics

@usableFromInline
internal final class _InitializerAnalyzer {
    
    @usableFromInline
    internal let _syntacticInitializer: SyntacticDeclaration
    
    @usableFromInline
    internal let _container: _Container
    
    @usableFromInline
    internal var _semanticInitializer: SemanticInitializer?
    
    @inlinable
    internal init(for declaration: SyntacticDeclaration, in container: _Container) throws(SemanticAnalysisError) {
        guard case let .initializer(_, body) = declaration.kind else {
            preconditionFailure("The declaration is not an initializer")
        }
        guard let syntacticContainer = container.syntacticDeclaration else {
            preconditionFailure("The initializer is declared in a module")
        }
        if syntacticContainer.accessLevel == .private, declaration.accessLevel == .public {
            throw switch syntacticContainer.kind {
            case .protocol:
                .publicMemberDeclaredInPrivateProtocol(at: declaration.location)
            case .structure:
                .publicMemberDeclaredInPrivateStructure(at: declaration.location)
            default:
                preconditionFailure("The initializer is not declared in a protocol or structure")
            }
        }
        if case .structure = syntacticContainer.kind, body == nil {
            throw .initializerWithNoBodyInStructure(at: declaration.location)
        }
        self._syntacticInitializer = declaration
        self._container = container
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
    internal func declareSemanticInitializer() throws(SemanticAnalysisError) {
        guard case let .initializer(parameters, _) = _syntacticInitializer.kind else {
            preconditionFailure("The declaration is not an initializer")
        }
        precondition(_semanticInitializer == nil, "The initializer is already declared")
        _semanticInitializer = SemanticInitializer(
            accessLevel: _syntacticInitializer.accessLevel,
            parameters: <#T##[SemanticParameter]#>,
            at: _syntacticInitializer.location
        )
    }
    
    @inlinable
    internal func defineSemanticInitializer() throws(SemanticAnalysisError) {
        guard case let .initializer(parameters, body) = _syntacticInitializer.kind else {
            preconditionFailure("The declaration is not an initializer")
        }
        if _semanticInitializer == nil {
            try declareSemanticInitializer()
        }
        if let body {
            precondition(_semanticInitializer.unsafelyUnwrapped.body == nil, "The initializer is already defined")
        }
    }
    
    @inlinable
    internal var semanticInitializer: SemanticInitializer? { _semanticInitializer }
}
