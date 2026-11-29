import Tokens
import Syntax
import Semantics

@usableFromInline
internal final class _Analyzer {
    
    @usableFromInline
    internal var _moduleAnalyzers = [] as [_ModuleAnalyzer]
    
    @usableFromInline
    internal var _publicProtocolAnalyzersForNames = [:] as [Identifier: _ProtocolAnalyzer]
    
    @usableFromInline
    internal var _publicStructureAnalyzersForNames = [:] as [Identifier: _StructureAnalyzer]
    
    @usableFromInline
    internal var _publicConstantAnalyzersForNames = [:] as [Identifier: _ConstantAnalyzer]
    
    @usableFromInline
    internal var _publicVariableAnalyzersForNames = [:] as [Identifier: _VariableAnalyzer]
    
    @usableFromInline
    internal var _privateTypeNames = [] as Set<Identifier>
    
    @usableFromInline
    internal var _privateConstantOrVariableNames = [] as Set<Identifier>
    
    @usableFromInline
    internal var _privateFunctionNames = [] as Set<Identifier>
    
    @usableFromInline
    internal var _publicFunctionNames = [] as Set<Identifier>
    
    @usableFromInline
    internal var _privateUnlabeledFunctionNames = [] as Set<Identifier>
    
    @usableFromInline
    internal var _publicUnlabeledFunctionNames = [] as Set<Identifier>
    
    @usableFromInline
    internal var _externalNames = [] as Set<Identifier>
    
    @inlinable
    internal init(for modules: [SyntacticModule]) {
        let modules = [_syntacticStandardLibrary] + modules
        self._moduleAnalyzers = modules.map { module in _ModuleAnalyzer(for: module, in: self) }
    }
    
    @inlinable
    internal func registerDeclarations() throws(SemanticAnalysisError) {
        for moduleAnalyzer in _moduleAnalyzers {
            try moduleAnalyzer.registerDeclarations()
        }
    }
    
    @inlinable
    internal func analyzeDeclarations() throws(SemanticAnalysisError) {
        for moduleAnalyzer in _moduleAnalyzers {
            try moduleAnalyzer.analyzeDeclarations()
        }
    }
    
    @inlinable
    internal func takeSemanticProtocols() -> [SemanticProtocol] {
        _moduleAnalyzers.flatMap { moduleAnalyzer in moduleAnalyzer.takeSemanticProtocols() }
    }
    
    @inlinable
    internal func takeSemanticStructures() -> [SemanticStructure] {
        _moduleAnalyzers.flatMap { moduleAnalyzer in moduleAnalyzer.takeSemanticStructures() }
    }
    
    @inlinable
    internal func takeSemanticConstants() -> [SemanticConstant] {
        _moduleAnalyzers.flatMap { moduleAnalyzer in moduleAnalyzer.takeSemanticConstants() }
    }
    
    @inlinable
    internal func takeSemanticVariables() -> [SemanticVariable] {
        _moduleAnalyzers.flatMap { moduleAnalyzer in moduleAnalyzer.takeSemanticVariables() }
    }
    
    @inlinable
    internal func takeSemanticFunctions() -> [SemanticFunction] {
        _moduleAnalyzers.flatMap { moduleAnalyzer in moduleAnalyzer.takeSemanticFunctions() }
    }
    
    @inlinable
    internal func _insertExternalName(_ name: Identifier, at location: SourceLocation?) throws(SemanticAnalysisError) {
        guard !_externalNames.contains(name) else {
            throw .invalidRedeclaration(of: name, at: location)
        }
        _externalNames.insert(name)
    }
    
    @inlinable
    internal func _hasDeclaration(named name: Identifier) -> Bool {
        _hasTypeDeclaration(named: name)
            || _hasConstantOrVariable(named: name)
            || _hasFunction(named: name)
    }
    
    @inlinable
    internal func _hasPublicDeclaration(named name: Identifier) -> Bool {
        _hasPublicTypeDeclaration(named: name)
            || _hasPublicConstantOrVariable(named: name)
            || _hasPublicFunction(named: name)
    }
    
    @inlinable
    internal func _hasUnlabeledDeclaration(named name: Identifier) -> Bool {
        _hasTypeDeclaration(named: name)
            || _hasConstantOrVariable(named: name)
            || _hasUnlabeledFunction(named: name)
    }
    
    @inlinable
    internal func _hasPublicUnlabeledDeclaration(named name: Identifier) -> Bool {
        _hasPublicTypeDeclaration(named: name)
            || _hasPublicConstantOrVariable(named: name)
            || _hasPublicUnlabeledFunction(named: name)
    }
    
    @inlinable
    internal func _hasTypeDeclaration(named name: Identifier) -> Bool {
        _hasPrivateTypeDeclaration(named: name)
            || _hasPublicTypeDeclaration(named: name)
    }
    
    @inlinable
    internal func _hasPrivateTypeDeclaration(named name: Identifier) -> Bool {
        _privateTypeNames.contains(name)
    }
    
    @inlinable
    internal func _hasPublicTypeDeclaration(named name: Identifier) -> Bool {
        _publicProtocolAnalyzersForNames.keys.contains(name)
            || _publicStructureAnalyzersForNames.keys.contains(name)
    }
    
    @inlinable
    internal func _hasConstantOrVariable(named name: Identifier) -> Bool {
        _hasPrivateConstantOrVariable(named: name)
            || _hasPublicConstantOrVariable(named: name)
    }
    
    @inlinable
    internal func _hasPrivateConstantOrVariable(named name: Identifier) -> Bool {
        _privateConstantOrVariableNames.contains(name)
    }
    
    @inlinable
    internal func _hasPublicConstantOrVariable(named name: Identifier) -> Bool {
        _publicConstantAnalyzersForNames.keys.contains(name)
            || _publicVariableAnalyzersForNames.keys.contains(name)
    }
    
    @inlinable
    internal func _hasFunction(named name: Identifier) -> Bool {
        _hasPrivateFunction(named: name)
            || _hasPublicFunction(named: name)
    }
    
    @inlinable
    internal func _hasPrivateFunction(named name: Identifier) -> Bool {
        _privateFunctionNames.contains(name)
    }
    
    @inlinable
    internal func _hasPublicFunction(named name: Identifier) -> Bool {
        _publicFunctionNames.contains(name)
    }
    
    @inlinable
    internal func _hasUnlabeledFunction(named name: Identifier) -> Bool {
        _hasPrivateUnlabeledFunction(named: name)
            || _hasPublicUnlabeledFunction(named: name)
    }
    
    @inlinable
    internal func _hasPrivateUnlabeledFunction(named name: Identifier) -> Bool {
        _privateUnlabeledFunctionNames.contains(name)
    }
    
    @inlinable
    internal func _hasPublicUnlabeledFunction(named name: Identifier) -> Bool {
        _publicUnlabeledFunctionNames.contains(name)
    }
}
