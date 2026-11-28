import OrderedCollections

import Tokens
import Syntax
import Semantics

@usableFromInline
internal final class _ProtocolAnalyzer {
    
    @usableFromInline
    internal let _syntacticProtocol: SyntacticDeclaration
    
    @usableFromInline
    internal weak let _moduleAnalyzer: _ModuleAnalyzer?
    
    @usableFromInline
    internal var _propertyAnalyzersForNames = [:] as OrderedDictionary<Identifier, _PropertyAnalyzer>
    
    @usableFromInline
    internal var _initializerAnalyzers = [] as [_InitializerAnalyzer]
    
    @usableFromInline
    internal var _functionAnalyzers = [] as [_FunctionAnalyzer]
    
    @usableFromInline
    internal var _unlabeledFunctionNames = [] as Set<Identifier>
    
    @usableFromInline
    internal var _semanticProtocol: SemanticProtocol?
    
    @inlinable
    internal init(for syntacticProtocol: SyntacticDeclaration, in moduleAnalyzer: _ModuleAnalyzer) {
        guard case .protocol = syntacticProtocol.kind else {
            preconditionFailure("The declaration is not a protocol declaration")
        }
        self._syntacticProtocol = syntacticProtocol
        self._moduleAnalyzer = moduleAnalyzer
    }
    
    @inlinable
    internal func registerDeclarations() throws(SemanticAnalysisError) {
        guard case let .protocol(_, _, members) = _syntacticProtocol.kind else {
            preconditionFailure("The declaration is not a protocol declaration")
        }
        guard let _moduleAnalyzer else {
            preconditionFailure("The module analyzer has been deallocated")
        }
        for member in members {
            if _syntacticProtocol.accessLevel == .private, member.accessLevel == .public {
                throw .publicMemberDeclaredInPrivateProtocol(at: member.location)
            }
            switch member.kind {
            case .protocol, .structure:
                throw .typeDeclaredInProtocol(at: member.location)
            case let .constant(name, isExternal, _, _), let .variable(name, isExternal, _, _):
                guard !isExternal else {
                    throw .externalMemberDeclaration(at: member.location)
                }
                guard !_hasUnlabeledDeclaration(named: name) else {
                    throw .invalidRedeclaration(of: name, at: member.location)
                }
                _propertyAnalyzersForNames[name] = _PropertyAnalyzer(for: member, in: _moduleAnalyzer)
            case .initializer:
                _initializerAnalyzers.append(_InitializerAnalyzer(for: member, in: _moduleAnalyzer))
            case let .function(name, isExternal, parameters, _, _):
                guard !isExternal else {
                    throw .externalMemberDeclaration(at: member.location)
                }
                _functionAnalyzers.append(_FunctionAnalyzer(for: member, in: _moduleAnalyzer))
                if parameters.isEmpty {
                    guard !_hasConstantOrVariable(named: name) else {
                        throw .invalidRedeclaration(of: name, at: member.location)
                    }
                    _unlabeledFunctionNames.insert(name)
                }
            }
        }
    }
    
    @inlinable
    internal func _hasUnlabeledDeclaration(named name: Identifier) -> Bool {
        _hasConstantOrVariable(named: name) || _hasUnlabeledFunction(named: name)
    }
    
    @inlinable
    internal func _hasConstantOrVariable(named name: Identifier) -> Bool {
        _propertyAnalyzersForNames.keys.contains(name)
    }
    
    @inlinable
    internal func _hasUnlabeledFunction(named name: Identifier) -> Bool {
        _unlabeledFunctionNames.contains(name)
    }
}
