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
    internal var _functionNames = [] as Set<Identifier>
    
    @usableFromInline
    internal var _semanticProtocol: SemanticProtocol?
    
    @usableFromInline
    internal var _isDeclaringProtocol = false
    
    @inlinable
    internal init(for declaration: SyntacticDeclaration, in moduleAnalyzer: _ModuleAnalyzer) {
        guard case .protocol = declaration.kind else {
            preconditionFailure("The declaration is not a protocol")
        }
        self._syntacticProtocol = declaration
        self._moduleAnalyzer = moduleAnalyzer
    }
    
    @inlinable
    internal func makeSubAnalyzers() throws(SemanticAnalysisError) {
        guard case let .protocol(_, _, members) = _syntacticProtocol.kind else {
            preconditionFailure("The declaration is not a protocol")
        }
        for member in members {
            switch member.kind {
            case .protocol, .structure:
                throw .typeDeclaredInProtocol(at: member.location)
            case let .constant(name, _, _, _), let .variable(name, _, _, _):
                guard !_hasDeclaration(named: name) else {
                    throw .invalidRedeclaration(of: name, at: member.location)
                }
                _propertyAnalyzersForNames[name] = try _PropertyAnalyzer(for: member, in: self)
            case .initializer:
                _initializerAnalyzers.append(try _InitializerAnalyzer(for: member, in: self))
            case let .function(name, _, _, _, _):
                guard !_hasNonFunctionDeclaration(named: name) else {
                    throw .invalidRedeclaration(of: name, at: member.location)
                }
                _functionAnalyzers.append(try _FunctionAnalyzer(for: member, in: self))
                _functionNames.insert(name)
            }
        }
    }
    
    @inlinable
    internal func declareSemanticProtocol() throws(SemanticAnalysisError) {
        guard case let .protocol(name, conformances, _) = _syntacticProtocol.kind else {
            preconditionFailure("The declaration is not a protocol")
        }
        guard let _moduleAnalyzer else {
            preconditionFailure("The module analyzer has been deallocated")
        }
        precondition(_semanticProtocol == nil, "The protocol \"\(name)\" is already declared")
        _isDeclaringProtocol = true
        defer {
            _isDeclaringProtocol = false
        }
        _semanticProtocol = SemanticProtocol(
            name,
            accessLevel: _syntacticProtocol.accessLevel,
            conformances: try conformances.map { conformance throws(SemanticAnalysisError) in <#T##SemanticType#> },
            at: _syntacticProtocol.location
        )
    }
    
    @inlinable
    internal func defineSemanticProtocol() throws(SemanticAnalysisError) {
        if _semanticProtocol == nil {
            try declareSemanticProtocol()
        }
        for propertyAnalyzer in _propertyAnalyzersForNames.values where propertyAnalyzer.semanticProperty == nil {
            try propertyAnalyzer.defineSemanticProperty()
        }
        for initializerAnalyzer in _initializerAnalyzers {
            try initializerAnalyzer.declareSemanticInitializer()
        }
        for functionAnalyzer in _functionAnalyzers {
            try functionAnalyzer.declareSemanticFunction()
        }
        _semanticProtocol.unsafelyUnwrapped.properties = _propertyAnalyzersForNames.values.map { propertyAnalyzer in
            propertyAnalyzer.semanticProperty.unsafelyUnwrapped
        }
        _semanticProtocol.unsafelyUnwrapped.initializers = _initializerAnalyzers.map { initializerAnalyzer in
            initializerAnalyzer.semanticInitializer.unsafelyUnwrapped
        }
        _semanticProtocol.unsafelyUnwrapped.functions = _functionAnalyzers.map { functionAnalyzer in
            functionAnalyzer.semanticFunction.unsafelyUnwrapped
        }
    }
    
    @inlinable
    internal var semanticProtocol: SemanticProtocol? { _semanticProtocol }
    
    @inlinable
    internal func _hasDeclaration(named name: Identifier) -> Bool {
        _functionNames.contains(name) || _hasNonFunctionDeclaration(named: name)
    }
    
    @inlinable
    internal func _hasNonFunctionDeclaration(named name: Identifier) -> Bool {
        _propertyAnalyzersForNames.keys.contains(name)
    }
}
