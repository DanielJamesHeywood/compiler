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
    internal init(for syntacticModule: SyntacticModule, in analyzer: _Analyzer) {
        self._syntacticModule = syntacticModule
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
    internal func declareDeclarations() throws(SemanticAnalysisError) {
        for protocolAnalyzer in _protocolAnalyzersForNames.values {
            try protocolAnalyzer.declareDeclarations()
        }
        for structureAnalyzer in _structureAnalyzersForNames.values {
            try structureAnalyzer.declareDeclarations()
        }
        for constantAnalyzer in _constantAnalyzersForNames.values {
            try constantAnalyzer.declareSemanticConstant()
        }
        for variableAnalyzer in _variableAnalyzersForNames.values {
            try variableAnalyzer.declareSemanticVariable()
        }
        for functionAnalyzer in _functionAnalyzers {
            try functionAnalyzer.declareSemanticFunction()
        }
    }
    
    @inlinable
    internal func defineDeclarations() {
        for protocolAnalyzer in _protocolAnalyzersForNames.values {
            protocolAnalyzer.defineSemanticProtocol()
        }
        for structureAnalyzer in _structureAnalyzersForNames.values {
            structureAnalyzer.defineDeclarations()
        }
    }
    
    @inlinable
    internal func analyzeDeclarations() throws(SemanticAnalysisError) {
        for protocolAnalyzer in _protocolAnalyzersForNames.values {
            try protocolAnalyzer.analyzeDeclarations()
        }
        for structureAnalyzer in _structureAnalyzersForNames.values {
            try structureAnalyzer.analyzeDeclarations()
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
    internal func takeSemanticProtocols() -> [SemanticProtocol] {
        _protocolAnalyzersForNames.values.map { protocolAnalyzer in
            guard let semanticProtocol = protocolAnalyzer._semanticProtocol.take() else {
                preconditionFailure("The protocol has not been declared or has already been taken")
            }
            return semanticProtocol
        }
    }
    
    @inlinable
    internal func takeSemanticStructures() -> [SemanticStructure] {
        _structureAnalyzersForNames.values.map { structureAnalyzer in
            guard let semanticStructure = structureAnalyzer._semanticStructure.take() else {
                preconditionFailure("The structure has not been declared or has already been taken")
            }
            return semanticStructure
        }
    }
    
    @inlinable
    internal func takeSemanticConstants() -> [SemanticConstant] {
        _constantAnalyzersForNames.values.map { constantAnalyzer in
            guard let semanticConstant = constantAnalyzer._semanticConstant.take() else {
                preconditionFailure("The constant has not been declared or has already been taken")
            }
            return semanticConstant
        }
    }
    
    @inlinable
    internal func takeSemanticVariables() -> [SemanticVariable] {
        _variableAnalyzersForNames.values.map { variableAnalyzer in
            guard let semanticVariable = variableAnalyzer._semanticVariable.take() else {
                preconditionFailure("The variable has not been declared or has already been taken")
            }
            return semanticVariable
        }
    }
    
    @inlinable
    internal func takeSemanticFunctions() -> [SemanticFunction] {
        _functionAnalyzers.map { functionAnalyzer in
            guard let semanticFunction = functionAnalyzer._semanticFunction.take() else {
                preconditionFailure("The function has not been declared or has already been taken")
            }
            return semanticFunction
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
    internal func _protocolAnalyzer(
        for syntacticType: SyntacticType
    ) throws(SemanticAnalysisError) -> _ProtocolAnalyzer {
        switch syntacticType.kind {
        case let .identifier(name):
            guard let protocolAnalyzer = _protocolAnalyzer(named: name) else {
                throw _structureAnalyzer(named: name) != nil ?
                    .structureUsedAsProtocol(named: name, at: syntacticType.location) :
                    .undeclaredIdentifier(name, at: syntacticType.location)
            }
            return protocolAnalyzer
        case let .member(name, of: syntacticBase):
            let baseStructureAnalyzer = try _structureAnalyzer(for: syntacticBase)
            guard let protocolAnalyzer = baseStructureAnalyzer._protocolAnalyzer(named: name) else {
                throw baseStructureAnalyzer._hasStructureDeclaration(named: name) ?
                    .structureUsedAsProtocol(named: name, at: syntacticType.location) :
                    .undeclaredIdentifier(name, at: syntacticType.location)
            }
            if protocolAnalyzer._syntacticProtocol.accessLevel == .private, protocolAnalyzer._moduleAnalyzer !== self {
                throw .useOfInaccessibleProtocol(named: name, at: syntacticType.location)
            }
            return protocolAnalyzer
        default:
            preconditionFailure("The type is primitive")
        }
    }
    
    @inlinable
    internal func _structureAnalyzer(
        for syntacticType: SyntacticType
    ) throws(SemanticAnalysisError) -> _StructureAnalyzer {
        switch syntacticType.kind {
        case let .identifier(name):
            guard let structureAnalyzer = _structureAnalyzer(named: name) else {
                throw _protocolAnalyzer(named: name) != nil ?
                    .protocolUsedAsStructure(named: name, at: syntacticType.location) :
                    .undeclaredIdentifier(name, at: syntacticType.location)
            }
            return structureAnalyzer
        case let .member(name, of: syntacticBase):
            let baseStructureAnalyzer = try _structureAnalyzer(for: syntacticBase)
            guard let structureAnalyzer = baseStructureAnalyzer._structureAnalyzer(named: name) else {
                throw baseStructureAnalyzer._hasProtocolDeclaration(named: name) ?
                    .protocolUsedAsStructure(named: name, at: syntacticType.location) :
                    .undeclaredIdentifier(name, at: syntacticType.location)
            }
            if structureAnalyzer._syntacticStructure.accessLevel == .private, structureAnalyzer._moduleAnalyzer !== self {
                throw .useOfInaccessibleStructure(named: name, at: syntacticType.location)
            }
            return structureAnalyzer
        default:
            preconditionFailure("The type is primitive")
        }
    }
    
    @inlinable
    internal func _semanticProtocol(
        for syntacticType: SyntacticType
    ) throws(SemanticAnalysisError) -> SemanticProtocol {
        let protocolAnalyzer = try _protocolAnalyzer(for: syntacticType)
        if let <#constant name#> = protocolAnalyzer._semanticProtocol {
            <#statements#>
        }
        if protocolAnalyzer._semanticProtocol == nil {
            try protocolAnalyzer.declareSemanticProtocol()
        }
        return protocolAnalyzer._semanticProtocol.unsafelyUnwrapped
    }
    
    @inlinable
    internal func _semanticStructure(
        for syntacticType: SyntacticType
    ) throws(SemanticAnalysisError) -> SemanticStructure {
        let structureAnalyzer = try _structureAnalyzer(for: syntacticType)
        if structureAnalyzer._semanticStructure == nil {
            try structureAnalyzer.declareSemanticStructure()
        }
        return structureAnalyzer._semanticStructure.unsafelyUnwrapped
    }
    
    @inlinable
    internal func _semanticType(for syntacticType: SyntacticType) throws(SemanticAnalysisError) -> SemanticType {
        switch syntacticType.kind {
        case .identifier, .member:
            .structure(try _semanticStructure(for: syntacticType), at: syntacticType.location)
        case let .integerPrimitive(bitWidth):
            .integerPrimitive(bitWidth: bitWidth, at: syntacticType.location)
        case let .bytePrimitive(bitWidth):
            .bytePrimitive(bitWidth: bitWidth, at: syntacticType.location)
        }
    }
    
    @inlinable
    internal func _semanticParameters(
        for syntacticParameters: [SyntacticParameter]
    ) throws(SemanticAnalysisError) -> [SemanticParameter] {
        var semanticParameters = [] as [SemanticParameter]
        for syntacticParameter in syntacticParameters {
            guard !semanticParameters.contains(where: { parameter in parameter.name == syntacticParameter.name }) else {
                throw .invalidRedeclaration(of: syntacticParameter.name, at: syntacticParameter.location)
            }
            semanticParameters.append(
                SemanticParameter(
                    syntacticParameter.name,
                    label: syntacticParameter.label,
                    type: try _semanticType(for: syntacticParameter.type),
                    defaultValue: nil,
                    at: syntacticParameter.location
                )
            )
        }
        return semanticParameters
    }
    
    @inlinable
    internal func _defineDefaultValues(
        of parameters: [SemanticParameter],
        for syntacticParameters: [SyntacticParameter]
    ) throws(SemanticAnalysisError) {
        for (parameter, syntacticParameter) in zip(parameters, syntacticParameters) {
            guard let syntacticDefaultValue = syntacticParameter.defaultValue else {
                continue
            }
            parameter.defaultValue = try _BodyAnalyzer(forValueIn: self)._semanticExpression(
                for: syntacticDefaultValue,
                expecting: parameter.type
            )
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
}
