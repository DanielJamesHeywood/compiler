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
    
    @usableFromInline
    internal var _unlabeledFunctionNames = [] as Set<Identifier>
    
    @inlinable
    internal init(for module: SyntacticModule, in analyzer: _Analyzer) {
        self._syntacticModule = module
        self._analyzer = analyzer
    }
    
    @inlinable
    internal func registerDeclarations() throws(SemanticAnalysisError) {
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
                    _analyzer._privateTypeNames.insert(name)
                }
                try protocolAnalyzer.registerDeclarations()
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
                    _analyzer._privateTypeNames.insert(name)
                }
                try structureAnalyzer.registerDeclarations()
            case let .constant(name, isExternal, _, _):
                guard !_hasUnlabeledDeclaration(named: name) else {
                    throw .invalidRedeclaration(of: name, at: declaration.location)
                }
                let constantAnalyzer = try _ConstantAnalyzer(for: declaration, in: self)
                _constantAnalyzersForNames[name] = constantAnalyzer
                if declaration.accessLevel == .public {
                    guard !_analyzer._hasUnlabeledDeclaration(named: name) else {
                        throw .invalidRedeclaration(of: name, at: declaration.location)
                    }
                    _analyzer._publicConstantAnalyzersForNames[name] = constantAnalyzer
                } else {
                    guard !_analyzer._hasPublicUnlabeledDeclaration(named: name) else {
                        throw .invalidRedeclaration(of: name, at: declaration.location)
                    }
                    _analyzer._privateConstantOrVariableNames.insert(name)
                }
                if isExternal {
                    try _analyzer._insertExternalName(name, at: declaration.location)
                }
            case let .variable(name, isExternal, _, _):
                guard !_hasUnlabeledDeclaration(named: name) else {
                    throw .invalidRedeclaration(of: name, at: declaration.location)
                }
                let variableAnalyzer = try _VariableAnalyzer(for: declaration, in: self)
                _variableAnalyzersForNames[name] = variableAnalyzer
                if declaration.accessLevel == .public {
                    guard !_analyzer._hasUnlabeledDeclaration(named: name) else {
                        throw .invalidRedeclaration(of: name, at: declaration.location)
                    }
                    _analyzer._publicVariableAnalyzersForNames[name] = variableAnalyzer
                } else {
                    guard !_analyzer._hasPublicUnlabeledDeclaration(named: name) else {
                        throw .invalidRedeclaration(of: name, at: declaration.location)
                    }
                    _analyzer._privateConstantOrVariableNames.insert(name)
                }
                if isExternal {
                    try _analyzer._insertExternalName(name, at: declaration.location)
                }
            case .initializer:
                throw .topLevelInitializer(at: declaration.location)
            case let .function(name, isExternal, parameters, _, _):
                guard !_hasTypeDeclaration(named: name) else {
                    throw .invalidRedeclaration(of: name, at: declaration.location)
                }
                _functionAnalyzers.append(try _FunctionAnalyzer(for: declaration, in: self))
                _functionNames.insert(name)
                if parameters.isEmpty {
                    guard !_hasConstantOrVariable(named: name) else {
                        throw .invalidRedeclaration(of: name, at: declaration.location)
                    }
                    _unlabeledFunctionNames.insert(name)
                }
                if declaration.accessLevel == .public {
                    guard !_analyzer._hasTypeDeclaration(named: name) else {
                        throw .invalidRedeclaration(of: name, at: declaration.location)
                    }
                    _analyzer._publicFunctionNames.insert(name)
                    if parameters.isEmpty {
                        guard !_analyzer._hasConstantOrVariable(named: name) else {
                            throw .invalidRedeclaration(of: name, at: declaration.location)
                        }
                        _analyzer._publicUnlabeledFunctionNames.insert(name)
                    }
                } else {
                    guard !_analyzer._hasPublicTypeDeclaration(named: name) else {
                        throw .invalidRedeclaration(of: name, at: declaration.location)
                    }
                    _analyzer._privateFunctionNames.insert(name)
                    if parameters.isEmpty {
                        guard !_analyzer._hasPublicConstantOrVariable(named: name) else {
                            throw .invalidRedeclaration(of: name, at: declaration.location)
                        }
                        _analyzer._privateUnlabeledFunctionNames.insert(name)
                    }
                }
                if isExternal {
                    try _analyzer._insertExternalName(name, at: declaration.location)
                }
            }
        }
    }
    
    @inlinable
    internal func analyzeDeclarations() throws(SemanticAnalysisError) {
        for protocolAnalyzer in _protocolAnalyzersForNames.values {
            try protocolAnalyzer.defineSemanticProtocol()
        }
        for structureAnalyzer in _structureAnalyzersForNames.values {
            try structureAnalyzer.defineSemanticStructure()
        }
        for constantAnalyzer in _constantAnalyzersForNames.values where constantAnalyzer._semanticConstant == nil {
            try constantAnalyzer.defineSemanticConstant()
        }
        for variableAnalyzer in _variableAnalyzersForNames.values where variableAnalyzer._semanticVariable == nil {
            try variableAnalyzer.defineSemanticVariable()
        }
        for functionAnalyzer in _functionAnalyzers {
            try functionAnalyzer.defineSemanticFunction()
        }
    }
    
    @inlinable
    internal func takeSemanticProtocols() -> [SemanticProtocol] { [] }
    
    @inlinable
    internal func takeSemanticStructures() -> [SemanticStructure] { [] }
    
    @inlinable
    internal func takeSemanticConstants() -> [SemanticConstant] { [] }
    
    @inlinable
    internal func takeSemanticVariables() -> [SemanticVariable] { [] }
    
    @inlinable
    internal func takeSemanticFunctions() -> [SemanticFunction] { [] }
    
    @inlinable
    internal func _semanticType(
        for type: SyntacticType
    ) throws(SemanticAnalysisError) -> SemanticType {
        switch type.kind {
        case .identifier, .member:
            .structure(try _semanticStructure(for: type), at: type.location)
        case let .integerPrimitive(bitWidth):
            .integerPrimitive(bitWidth: bitWidth, at: type.location)
        case let .bytePrimitive(bitWidth):
            .bytePrimitive(bitWidth: bitWidth, at: type.location)
        }
    }
    
    @inlinable
    internal func _semanticExpression(
        for expression: SyntacticExpression
    ) throws(SemanticAnalysisError) -> SemanticExpression {
        switch expression.kind {
        case let .identifier(identifier):
            fatalError()
        case .self:
            fatalError()
        case let .integerLiteral(literal):
            fatalError()
        case let .member(name, of: base):
            fatalError()
        case let .primitiveTruncation(of: value, to: type):
            fatalError()
        case let .primitiveBitCast(of: value, to: type):
            fatalError()
        }
    }
    
    @inlinable
    internal func _semanticProtocol(
        for type: SyntacticType
    ) throws(SemanticAnalysisError) -> SemanticProtocol {
        let protocolAnalyzer = try _protocolAnalyzer(for: type)
        if protocolAnalyzer._semanticProtocol == nil {
            try protocolAnalyzer.declareSemanticProtocol()
        }
        return protocolAnalyzer._semanticProtocol.unsafelyUnwrapped
    }
    
    @inlinable
    internal func _semanticStructure(
        for type: SyntacticType
    ) throws(SemanticAnalysisError) -> SemanticStructure {
        let structureAnalyzer = try _structureAnalyzer(for: type)
        if structureAnalyzer._semanticStructure == nil {
            try structureAnalyzer.declareSemanticStructure()
        }
        return structureAnalyzer._semanticStructure.unsafelyUnwrapped
    }
    
    @inlinable
    internal func _semanticConformances(
        for conformances: [SyntacticType]
    ) throws(SemanticAnalysisError) -> [SemanticProtocol] {
        var semanticConformances = [] as [SemanticProtocol]
        for conformance in conformances {
            semanticConformances.append(try _semanticProtocol(for: conformance))
        }
        return semanticConformances
    }
    
    @inlinable
    internal func _semanticParameters(
        for parameters: [SyntacticParameter]
    ) throws(SemanticAnalysisError) -> [SemanticParameter] {
        var semanticParameters = [] as [SemanticParameter]
        for parameter in parameters {
            semanticParameters.append(try _semanticParameter(for: parameter))
        }
        return semanticParameters
    }
    
    @inlinable
    internal func _semanticParameter(
        for parameter: SyntacticParameter
    ) throws(SemanticAnalysisError) -> SemanticParameter {
        let semanticType = try _semanticType(for: parameter.type)
        let semanticDefaultValue = if let defaultValue = parameter.defaultValue {
            try _semanticExpression(for: defaultValue)
        } else { nil as SemanticExpression? }
        return SemanticParameter(
            parameter.name,
            label: parameter.label,
            type: semanticType,
            defaultValue: semanticDefaultValue,
            at: parameter.location
        )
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
        _protocolAnalyzersForNames.keys.contains(name) || _structureAnalyzersForNames.keys.contains(name)
    }
    
    @inlinable
    internal func _hasConstantOrVariable(named name: Identifier) -> Bool {
        _constantAnalyzersForNames.keys.contains(name) || _variableAnalyzersForNames.keys.contains(name)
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
    internal func _protocolAnalyzer(for type: SyntacticType) throws(SemanticAnalysisError) -> _ProtocolAnalyzer {
        switch type.kind {
        case let .identifier(name):
            guard let protocolAnalyzer = _protocolAnalyzer(named: name) else {
                throw _structureAnalyzer(named: name) != nil ?
                    .structureUsedAsProtocol(named: name, at: type.location) :
                    .undeclaredIdentifier(name, at: type.location)
            }
            return protocolAnalyzer
        case let .member(name, of: base):
            let baseStructureAnalyzer = try _structureAnalyzer(for: base)
            guard let protocolAnalyzer = baseStructureAnalyzer._protocolAnalyzer(named: name) else {
                throw baseStructureAnalyzer._hasStructureDeclaration(named: name) ?
                    .structureUsedAsProtocol(named: name, at: type.location) :
                    .undeclaredIdentifier(name, at: type.location)
            }
            if protocolAnalyzer._syntacticProtocol.accessLevel == .private, protocolAnalyzer._moduleAnalyzer !== self {
                throw .useOfInaccessibleProtocol(named: name, at: type.location)
            }
            return protocolAnalyzer
        default:
            preconditionFailure("The type is primitive")
        }
    }
    
    @inlinable
    internal func _structureAnalyzer(for type: SyntacticType) throws(SemanticAnalysisError) -> _StructureAnalyzer {
        switch type.kind {
        case let .identifier(name):
            guard let structureAnalyzer = _structureAnalyzer(named: name) else {
                throw _protocolAnalyzer(named: name) != nil ?
                    .protocolUsedAsStructure(named: name, at: type.location) :
                    .undeclaredIdentifier(name, at: type.location)
            }
            return structureAnalyzer
        case let .member(name, of: base):
            let baseStructureAnalyzer = try _structureAnalyzer(for: base)
            guard let structureAnalyzer = baseStructureAnalyzer._structureAnalyzer(named: name) else {
                throw baseStructureAnalyzer._hasProtocolDeclaration(named: name) ?
                    .protocolUsedAsStructure(named: name, at: type.location) :
                    .undeclaredIdentifier(name, at: type.location)
            }
            if structureAnalyzer._syntacticStructure.accessLevel == .private, structureAnalyzer._moduleAnalyzer !== self {
                throw .useOfInaccessibleStructure(named: name, at: type.location)
            }
            return structureAnalyzer
        default:
            preconditionFailure("The type is primitive")
        }
    }
    
    @inlinable
    internal func _protocolAnalyzer(named name: Identifier) -> _ProtocolAnalyzer? {
        guard let _analyzer else {
            preconditionFailure("The analyzer has been deallocated")
        }
        return _protocolAnalyzersForNames[name] ?? _analyzer._publicProtocolAnalyzersForNames[name]
    }
    
    @inlinable
    internal func _structureAnalyzer(named name: Identifier) -> _StructureAnalyzer? {
        guard let _analyzer else {
            preconditionFailure("The analyzer has been deallocated")
        }
        return _structureAnalyzersForNames[name] ?? _analyzer._publicStructureAnalyzersForNames[name]
    }
    
    @inlinable
    internal func _constantAnalyzer(named name: Identifier) -> _ConstantAnalyzer? {
        guard let _analyzer else {
            preconditionFailure("The analyzer has been deallocated")
        }
        return _constantAnalyzersForNames[name] ?? _analyzer._publicConstantAnalyzersForNames[name]
    }
    
    @inlinable
    internal func _variableAnalyzer(named name: Identifier) -> _VariableAnalyzer? {
        guard let _analyzer else {
            preconditionFailure("The analyzer has been deallocated")
        }
        return _variableAnalyzersForNames[name] ?? _analyzer._publicVariableAnalyzersForNames[name]
    }
}
