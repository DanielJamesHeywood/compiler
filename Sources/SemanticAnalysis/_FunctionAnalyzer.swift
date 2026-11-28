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
    internal init(
        for syntacticFunction: SyntacticDeclaration,
        in container: _Container
    ) throws(SemanticAnalysisError) {
        guard case let .function(name, isExternal, _, _, body) = syntacticFunction.kind else {
            preconditionFailure("The declaration is not a function declaration")
        }
        if let syntacticContainer = container._syntacticDeclaration {
            guard !isExternal else {
                throw .externalMemberDeclaration(at: syntacticFunction.location)
            }
            if syntacticContainer.accessLevel == .private, syntacticFunction.accessLevel == .public {
                throw switch syntacticContainer.kind {
                case .protocol:
                    .publicMemberDeclaredInPrivateProtocol(at: syntacticFunction.location)
                case .structure:
                    .publicMemberDeclaredInPrivateStructure(at: syntacticFunction.location)
                default:
                    preconditionFailure("The function is not declared in a protocol or structure")
                }
            }
            if case .structure = syntacticContainer.kind, body == nil {
                throw .functionWithNoBodyInStructure(named: name, at: syntacticFunction.location)
            }
        } else if !isExternal, body == nil {
            throw .nonExternalFunctionWithNoBody(named: name, at: syntacticFunction.location)
        }
        self._syntacticFunction = syntacticFunction
        self._container = container
    }
    
    @inlinable
    internal convenience init(
        for syntacticFunction: SyntacticDeclaration,
        in moduleAnalyzer: _ModuleAnalyzer
    ) throws(SemanticAnalysisError) {
        try self.init(for: syntacticFunction, in: _Container(moduleAnalyzer))
    }
    
    @inlinable
    internal convenience init(
        for syntacticFunction: SyntacticDeclaration,
        in protocolAnalyzer: _ProtocolAnalyzer
    ) throws(SemanticAnalysisError) {
        try self.init(for: syntacticFunction, in: _Container(protocolAnalyzer))
    }
    
    @inlinable
    internal convenience init(
        for syntacticFunction: SyntacticDeclaration,
        in structureAnalyzer: _StructureAnalyzer
    ) throws(SemanticAnalysisError) {
        try self.init(for: syntacticFunction, in: _Container(structureAnalyzer))
    }
}
