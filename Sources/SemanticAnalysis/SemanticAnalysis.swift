import Syntax
import Semantics

extension SemanticModule {
    
    @inlinable
    public convenience init(analyzing modules: [SyntacticModule]) throws(SemanticAnalysisError) {
        let analyzer = _Analyzer(for: modules)
        try analyzer.registerDeclarations()
        try analyzer.analyzeDeclarations()
        self.init()
        self.protocols = analyzer.takeSemanticProtocols()
        self.structures = analyzer.takeSemanticStructures()
        self.constants = analyzer.takeSemanticConstants()
        self.variables = analyzer.takeSemanticVariables()
        self.functions = analyzer.takeSemanticFunctions()
    }
}
