import OrderedCollections

import Tokens
import Syntax
import Semantics

@usableFromInline
internal final class _ModuleAnalyzer {
    
    @usableFromInline
    internal let _syntacticModule: SyntacticModule
    
    @usableFromInline
    internal weak let _analyzer: _Analyzer?
    
    @usableFromInline
    internal var _protocolAnalyzersForNames = [:] as OrderedDictionary<Identifier, _ProtocolAnalyzer>
    
    @usableFromInline
    internal var _structureAnalyzersForNames = [:] as OrderedDictionary<Identifier, _StructureAnalyzer>
    
    @usableFromInline
    internal var _constantAnalyzersForNames = [:] as OrderedDictionary<Identifier, _ConstantAnalyzer>
    
    @usableFromInline
    internal var _variableAnalyzersForNames = [:] as OrderedDictionary<Identifier, _VariableAnalyzer>
    
    @usableFromInline
    internal var _functionAnalyzers = [] as [_FunctionAnalyzer]
    
    @usableFromInline
    internal var _functionNames = [] as Set<Identifier>
    
    @inlinable
    internal init(for module: SyntacticModule, in analyzer: _Analyzer) {
        self._syntacticModule = module
        self._analyzer = analyzer
    }
    
    @inlinable
    internal func makeSubAnalyzers() throws(SemanticAnalysisError) {
        guard let _analyzer else {
            preconditionFailure("The analyzer has been deallocated")
        }
        for declaration in _syntacticModule.declarations {
            switch declaration.kind {
            case let .protocol(name, _, _):
                guard !_hasDeclaration(named: name) else {
                    throw .invalidRedeclaration(of: name, at: declaration.location)
                }
                let protocolAnalyzer = _ProtocolAnalyzer(for: declaration, in: self)
                _protocolAnalyzersForNames[name] = protocolAnalyzer
                if declaration.accessLevel == .public {
                    guard !_analyzer._hasDeclaration(named: name) else {
                        throw .invalidRedeclaration(of: name, at: declaration.location)
                    }
                    _analyzer._publicProtocolAnalyzersForNames[name] = protocolAnalyzer
                } else {
                    guard !_analyzer._hasPublicDeclaration(named: name) else {
                        throw .invalidRedeclaration(of: name, at: declaration.location)
                    }
                    _analyzer._privateNonFunctionNames.insert(name)
                }
                try protocolAnalyzer.makeSubAnalyzers()
            case let .structure(name, _, _, _):
                guard !_hasDeclaration(named: name) else {
                    throw .invalidRedeclaration(of: name, at: declaration.location)
                }
                let structureAnalyzer = _StructureAnalyzer(for: declaration, in: self)
                _structureAnalyzersForNames[name] = structureAnalyzer
                if declaration.accessLevel == .public {
                    guard !_analyzer._hasDeclaration(named: name) else {
                        throw .invalidRedeclaration(of: name, at: declaration.location)
                    }
                    _analyzer._publicStructureAnalyzersForNames[name] = structureAnalyzer
                } else {
                    guard !_analyzer._hasPublicDeclaration(named: name) else {
                        throw .invalidRedeclaration(of: name, at: declaration.location)
                    }
                    _analyzer._privateNonFunctionNames.insert(name)
                }
                try structureAnalyzer.makeSubAnalyzers()
            case let .constant(name, isExternal, _, _):
                guard !_hasDeclaration(named: name) else {
                    throw .invalidRedeclaration(of: name, at: declaration.location)
                }
                let constantAnalyzer = try _ConstantAnalyzer(for: declaration, in: self)
                _constantAnalyzersForNames[name] = constantAnalyzer
                if declaration.accessLevel == .public {
                    guard !_analyzer._hasDeclaration(named: name) else {
                        throw .invalidRedeclaration(of: name, at: declaration.location)
                    }
                    _analyzer._publicConstantAnalyzersForNames[name] = constantAnalyzer
                } else {
                    guard !_analyzer._hasPublicDeclaration(named: name) else {
                        throw .invalidRedeclaration(of: name, at: declaration.location)
                    }
                    _analyzer._privateNonFunctionNames.insert(name)
                }
                if isExternal {
                    try _analyzer._insertExternalName(name, at: declaration.location)
                }
            case let .variable(name, isExternal, _, _):
                guard !_hasDeclaration(named: name) else {
                    throw .invalidRedeclaration(of: name, at: declaration.location)
                }
                let variableAnalyzer = try _VariableAnalyzer(for: declaration, in: self)
                _variableAnalyzersForNames[name] = variableAnalyzer
                if declaration.accessLevel == .public {
                    guard !_analyzer._hasDeclaration(named: name) else {
                        throw .invalidRedeclaration(of: name, at: declaration.location)
                    }
                    _analyzer._publicVariableAnalyzersForNames[name] = variableAnalyzer
                } else {
                    guard !_analyzer._hasPublicDeclaration(named: name) else {
                        throw .invalidRedeclaration(of: name, at: declaration.location)
                    }
                    _analyzer._privateNonFunctionNames.insert(name)
                }
                if isExternal {
                    try _analyzer._insertExternalName(name, at: declaration.location)
                }
            case .initializer:
                throw .topLevelInitializer(at: declaration.location)
            case let .function(name, isExternal, _, _, _):
                guard !_hasNonFunctionDeclaration(named: name) else {
                    throw .invalidRedeclaration(of: name, at: declaration.location)
                }
                _functionAnalyzers.append(try _FunctionAnalyzer(for: declaration, in: self))
                _functionNames.insert(name)
                if declaration.accessLevel == .public {
                    guard !_analyzer._hasNonFunctionDeclaration(named: name) else {
                        throw .invalidRedeclaration(of: name, at: declaration.location)
                    }
                    _analyzer._publicFunctionNames.insert(name)
                } else {
                    guard !_analyzer._hasPublicNonFunctionDeclaration(named: name) else {
                        throw .invalidRedeclaration(of: name, at: declaration.location)
                    }
                    _analyzer._privateFunctionNames.insert(name)
                }
                if isExternal {
                    try _analyzer._insertExternalName(name, at: declaration.location)
                }
            }
        }
    }
    
    @inlinable
    internal func defineSemanticDeclarations() throws(SemanticAnalysisError) {
        for protocolAnalyzer in _protocolAnalyzersForNames.values
            where !protocolAnalyzer._hasStartedDefiningProtocol {
            try protocolAnalyzer.defineSemanticProtocol()
        }
        for structureAnalyzer in _structureAnalyzersForNames.values
            where !structureAnalyzer._hasStartedDefiningStructure {
            try structureAnalyzer.defineSemanticStructure()
        }
        for constantAnalyzer in _constantAnalyzersForNames.values {
            try constantAnalyzer.defineSemanticConstant()
        }
        for variableAnalyzer in _variableAnalyzersForNames.values {
            try variableAnalyzer.defineSemanticVariable()
        }
        for functionAnalyzer in _functionAnalyzers {
            try functionAnalyzer.defineSemanticFunction()
        }
    }
    
    @inlinable
    internal var semanticProtocols: [SemanticProtocol] {
        _protocolAnalyzersForNames.values.compactMap(\.semanticProtocol)
    }
    
    @inlinable
    internal var semanticStructures: [SemanticStructure] {
        _structureAnalyzersForNames.values.compactMap(\.semanticStructure)
    }
    
    @inlinable
    internal var semanticConstants: [SemanticConstant] {
        _constantAnalyzersForNames.values.compactMap(\.semanticConstant)
    }
    
    @inlinable
    internal var semanticVariables: [SemanticVariable] {
        _variableAnalyzersForNames.values.compactMap(\.semanticVariable)
    }
    
    @inlinable
    internal var semanticFunctions: [SemanticFunction] {
        _functionAnalyzers.compactMap(\.semanticFunction)
    }
    
    @inlinable
    internal func _hasDeclaration(named name: Identifier) -> Bool {
        _functionNames.contains(name)
            || _hasNonFunctionDeclaration(named: name)
    }
    
    @inlinable
    internal func _hasNonFunctionDeclaration(named name: Identifier) -> Bool {
        _protocolAnalyzersForNames.keys.contains(name)
            || _structureAnalyzersForNames.keys.contains(name)
            || _constantAnalyzersForNames.keys.contains(name)
            || _variableAnalyzersForNames.keys.contains(name)
    }
}
