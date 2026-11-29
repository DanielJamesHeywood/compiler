import OrderedCollections

import Tokens
import Syntax
import Semantics

@usableFromInline
internal final class _StructureAnalyzer {
    
    @usableFromInline
    internal let _syntacticStructure: SyntacticDeclaration
    
    @usableFromInline
    internal weak let _moduleAnalyzer: _ModuleAnalyzer?
    
    @usableFromInline
    internal var _protocolAnalyzersForNames = [:] as OrderedDictionary<Identifier, _ProtocolAnalyzer>
    
    @usableFromInline
    internal var _structureAnalyzersForNames = [:] as OrderedDictionary<Identifier, _StructureAnalyzer>
    
    @usableFromInline
    internal var _propertyAnalyzersForNames = [:] as OrderedDictionary<Identifier, _PropertyAnalyzer>
    
    @usableFromInline
    internal var _initializerAnalyzers = [] as [_InitializerAnalyzer]
    
    @usableFromInline
    internal var _functionAnalyzers = [] as [_FunctionAnalyzer]
    
    @usableFromInline
    internal var _functionNames = [] as Set<Identifier>
    
    @usableFromInline
    internal var _unlabeledFunctionNames = [] as Set<Identifier>
    
    @usableFromInline
    internal var _semanticStructure: SemanticStructure?
    
    @inlinable
    internal init(for declaration: SyntacticDeclaration, in moduleAnalyzer: _ModuleAnalyzer) {
        guard case .structure = declaration.kind else {
            preconditionFailure("The declaration is not a structure")
        }
        self._syntacticStructure = declaration
        self._moduleAnalyzer = moduleAnalyzer
    }
    
    @inlinable
    internal func registerDeclarations() throws(SemanticAnalysisError) {
        guard case let .structure(_, _, _, members) = _syntacticStructure.kind else {
            preconditionFailure("The declaration is not a structure")
        }
        guard let _moduleAnalyzer else {
            preconditionFailure("The module analyzer has been deallocated")
        }
        for member in members {
            switch member.kind {
            case let .protocol(name, _, _):
                guard !_hasDeclaration(named: name) else {
                    throw .invalidRedeclaration(of: name, at: member.location)
                }
                if _syntacticStructure.accessLevel == .private, member.accessLevel == .public {
                    throw .publicMemberDeclaredInPrivateStructure(at: member.location)
                }
                let protocolAnalyzer = _ProtocolAnalyzer(for: member, in: _moduleAnalyzer)
                _protocolAnalyzersForNames[name] = protocolAnalyzer
                try protocolAnalyzer.registerDeclarations()
            case let .structure(name, isExternal, _, _):
                guard !_hasDeclaration(named: name) else {
                    throw .invalidRedeclaration(of: name, at: member.location)
                }
                guard !isExternal else {
                    throw .externalMemberDeclaration(at: member.location)
                }
                if _syntacticStructure.accessLevel == .private, member.accessLevel == .public {
                    throw .publicMemberDeclaredInPrivateStructure(at: member.location)
                }
                let structureAnalyzer = _StructureAnalyzer(for: member, in: _moduleAnalyzer)
                _structureAnalyzersForNames[name] = structureAnalyzer
                try structureAnalyzer.registerDeclarations()
            case let .constant(name, _, _, _), let .variable(name, _, _, _):
                guard !_hasUnlabeledDeclaration(named: name) else {
                    throw .invalidRedeclaration(of: name, at: member.location)
                }
                _propertyAnalyzersForNames[name] = try _PropertyAnalyzer(for: member, in: self)
            case .initializer:
                _initializerAnalyzers.append(try _InitializerAnalyzer(for: member, in: self))
            case let .function(name, _, parameters, _, _):
                guard !_hasTypeDeclaration(named: name) else {
                    throw .invalidRedeclaration(of: name, at: member.location)
                }
                _functionAnalyzers.append(try _FunctionAnalyzer(for: member, in: self))
                _functionNames.insert(name)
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
    internal func declareSemanticStructure() throws(SemanticAnalysisError) {
        guard case let .structure(name, isExternal, conformances, _) = _syntacticStructure.kind else {
            preconditionFailure("The declaration is not a structure")
        }
        guard let _moduleAnalyzer else {
            preconditionFailure("The module analyzer has been deallocated")
        }
        precondition(_semanticStructure == nil, "The structure \"\(name)\" is already declared")
        _semanticStructure = SemanticStructure(
            name,
            accessLevel: _syntacticStructure.accessLevel,
            isExternal: isExternal,
            conformances: try _moduleAnalyzer._semanticConformances(for: conformances),
            at: _syntacticStructure.location
        )
    }
    
    @inlinable
    internal func defineSemanticStructure() throws(SemanticAnalysisError) {
        if _semanticStructure == nil {
            try declareSemanticStructure()
        }
        for protocolAnalyzer in _protocolAnalyzersForNames.values {
            try protocolAnalyzer.defineSemanticProtocol()
        }
        for structureAnalyzer in _structureAnalyzersForNames.values {
            try structureAnalyzer.defineSemanticStructure()
        }
        for propertyAnalyzer in _propertyAnalyzersForNames.values where propertyAnalyzer._semanticProperty == nil {
            try propertyAnalyzer.defineSemanticProperty()
        }
        for initializerAnalyzer in _initializerAnalyzers {
            try initializerAnalyzer.declareSemanticInitializer()
        }
        for functionAnalyzer in _functionAnalyzers {
            try functionAnalyzer.declareSemanticFunction()
        }
        _semanticStructure.unsafelyUnwrapped.protocols = _protocolAnalyzersForNames.values.map { protocolAnalyzer in
            protocolAnalyzer._semanticProtocol.unsafelyUnwrapped
        }
        _semanticStructure.unsafelyUnwrapped.structures = _structureAnalyzersForNames.values.map { structureAnalyzer in
            structureAnalyzer._semanticStructure.unsafelyUnwrapped
        }
        _semanticStructure.unsafelyUnwrapped.properties = _propertyAnalyzersForNames.values.map { propertyAnalyzer in
            propertyAnalyzer._semanticProperty.unsafelyUnwrapped
        }
        _semanticStructure.unsafelyUnwrapped.initializers = _initializerAnalyzers.map { initializerAnalyzer in
            initializerAnalyzer._semanticInitializer.unsafelyUnwrapped
        }
        _semanticStructure.unsafelyUnwrapped.functions = _functionAnalyzers.map { functionAnalyzer in
            functionAnalyzer._semanticFunction.unsafelyUnwrapped
        }
    }
    
    @inlinable
    internal func _hasDeclaration(named name: Identifier) -> Bool {
        _hasTypeDeclaration(named: name) || _hasConstantOrVariable(named: name) || _hasFunction(named: name)
    }
    
    @inlinable
    internal func _hasUnlabeledDeclaration(named name: Identifier) -> Bool {
        _hasTypeDeclaration(named: name) || _hasConstantOrVariable(named: name) || _hasUnlabeledFunction(named: name)
    }
    
    @inlinable
    internal func _hasTypeDeclaration(named name: Identifier) -> Bool {
        _hasProtocolDeclaration(named: name) || _hasStructureDeclaration(named: name)
    }
    
    @inlinable
    internal func _hasProtocolDeclaration(named name: Identifier) -> Bool {
        _protocolAnalyzersForNames.keys.contains(name)
    }
    
    @inlinable
    internal func _hasStructureDeclaration(named name: Identifier) -> Bool {
        _structureAnalyzersForNames.keys.contains(name)
    }
    
    @inlinable
    internal func _hasConstantOrVariable(named name: Identifier) -> Bool {
        _propertyAnalyzersForNames.keys.contains(name)
    }
    
    @inlinable
    internal func _hasFunction(named name: Identifier) -> Bool {
        _functionNames.contains(name)
    }
    
    @inlinable
    internal func _hasUnlabeledFunction(named name: Identifier) -> Bool {
        _unlabeledFunctionNames.contains(name)
    }
    
    @inlinable
    internal func _protocolAnalyzer(named name: Identifier) -> _ProtocolAnalyzer? { _protocolAnalyzersForNames[name] }
    
    @inlinable
    internal func _structureAnalyzer(named name: Identifier) -> _StructureAnalyzer? { _structureAnalyzersForNames[name] }
}
