import Syntax
import Semantics

extension SemanticModule {
    
    @inlinable
    public convenience init(analyzing modules: [SyntacticModule]) throws(SemanticAnalysisError) {
        let analyzer = _Analyzer(for: modules)
        try analyzer.registerDeclarations()
        self.init()
        self.protocols = analyzer.semanticProtocols
        self.structures = analyzer.semanticStructures
        self.constants = analyzer.semanticConstants
        self.variables = analyzer.semanticVariables
        self.functions = analyzer.semanticFunctions
    }
}
