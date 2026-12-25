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
    internal var _privateFunctionNames = [] as Set<Identifier>
    
    @usableFromInline
    internal var _publicFunctionNames = [] as Set<Identifier>
    
    @usableFromInline
    internal var _privateNonFunctionNames = [] as Set<Identifier>
    
    @usableFromInline
    internal var _externalNames = [] as Set<Identifier>
    
    @inlinable
    internal init(for modules: [SyntacticModule]) {
        let modules = [_syntacticStandardLibrary] + modules
        self._moduleAnalyzers = modules.map { module in _ModuleAnalyzer(for: module, in: self) }
    }
    
    @inlinable
    internal func analyzeModules() throws(SemanticAnalysisError) {
        for moduleAnalyzer in _moduleAnalyzers {
            try moduleAnalyzer.makeSubAnalyzers()
        }
        for moduleAnalyzer in _moduleAnalyzers {
            try moduleAnalyzer.defineSemanticDeclarations()
        }
    }
    
    @inlinable
    internal var semanticProtocols: [SemanticProtocol] { _moduleAnalyzers.flatMap(\.semanticProtocols) }
    
    @inlinable
    internal var semanticStructures: [SemanticStructure] { _moduleAnalyzers.flatMap(\.semanticStructures) }
    
    @inlinable
    internal var semanticConstants: [SemanticConstant] { _moduleAnalyzers.flatMap(\.semanticConstants) }
    
    @inlinable
    internal var semanticVariables: [SemanticVariable] { _moduleAnalyzers.flatMap(\.semanticVariables) }
    
    @inlinable
    internal var semanticFunctions: [SemanticFunction] { _moduleAnalyzers.flatMap(\.semanticFunctions) }
    
    @inlinable
    internal func _insertExternalName(_ name: Identifier, at location: SourceLocation?) throws(SemanticAnalysisError) {
        guard !_externalNames.contains(name) else {
            throw .invalidRedeclaration(of: name, at: location)
        }
        _externalNames.insert(name)
    }
    
    @inlinable
    internal func _hasDeclaration(named name: Identifier) -> Bool {
        _privateFunctionNames.contains(name)
            || _publicFunctionNames.contains(name)
            || _hasNonFunctionDeclaration(named: name)
    }
    
    @inlinable
    internal func _hasPublicDeclaration(named name: Identifier) -> Bool {
        _publicFunctionNames.contains(name)
            || _hasPublicNonFunctionDeclaration(named: name)
    }
    
    @inlinable
    internal func _hasNonFunctionDeclaration(named name: Identifier) -> Bool {
        _privateNonFunctionNames.contains(name)
            || _hasPublicNonFunctionDeclaration(named: name)
    }
    
    @inlinable
    internal func _hasPublicNonFunctionDeclaration(named name: Identifier) -> Bool {
        _publicProtocolAnalyzersForNames.keys.contains(name)
            || _publicStructureAnalyzersForNames.keys.contains(name)
            || _publicConstantAnalyzersForNames.keys.contains(name)
            || _publicVariableAnalyzersForNames.keys.contains(name)
    }
}
