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
    
    @usableFromInline
    internal var _isDeclaringProtocol = false
    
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
        for member in members {
            switch member.kind {
            case .protocol, .structure:
                throw .typeDeclaredInProtocol(at: member.location)
            case let .constant(name, _, _, _), let .variable(name, _, _, _):
                guard !_hasUnlabeledDeclaration(named: name) else {
                    throw .invalidRedeclaration(of: name, at: member.location)
                }
                _propertyAnalyzersForNames[name] = try _PropertyAnalyzer(for: member, in: self)
            case .initializer:
                _initializerAnalyzers.append(try _InitializerAnalyzer(for: member, in: self))
            case let .function(name, _, parameters, _, _):
                _functionAnalyzers.append(try _FunctionAnalyzer(for: member, in: self))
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
    internal func declareSemanticProtocol() throws(SemanticAnalysisError) {
        guard case let .protocol(name, syntacticConformances, _) = _syntacticProtocol.kind else {
            preconditionFailure("The declaration is not a protocol declaration")
        }
        guard let _moduleAnalyzer else {
            preconditionFailure("The module analyzer has been deallocated")
        }
        precondition(_semanticProtocol == nil, "The protocol \"\(name)\" is already declared")
        guard !_isDeclaringProtocol else {
            throw <#T##SemanticAnalysisError#>
        }
        _isDeclaringProtocol = true
        defer {
            _isDeclaringProtocol = false
        }
        var semanticConformances = [] as [SemanticProtocol]
        for syntacticConformance in syntacticConformances {
            semanticConformances.append(try _moduleAnalyzer._semanticProtocol(for: syntacticConformance))
        }
        _semanticProtocol = SemanticProtocol(
            name,
            accessLevel: _syntacticProtocol.accessLevel,
            conformances: semanticConformances,
            at: _syntacticProtocol.location
        )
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
