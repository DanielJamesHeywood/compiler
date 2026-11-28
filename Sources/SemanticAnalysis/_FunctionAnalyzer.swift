import Syntax
import Semantics

@usableFromInline
internal final class _FunctionAnalyzer {
    
    @usableFromInline
    internal let _syntacticFunction: SyntacticDeclaration
    
    @usableFromInline
    internal weak let _moduleAnalyzer: _ModuleAnalyzer?
    
    @usableFromInline
    internal var _semanticFunction: SemanticFunction?
    
    @inlinable
    internal init(for syntacticFunction: SyntacticDeclaration, in moduleAnalyzer: _ModuleAnalyzer) {
        guard case .function = syntacticFunction.kind else {
            preconditionFailure("The declaration is not a function declaration")
        }
        self._syntacticFunction = syntacticFunction
        self._moduleAnalyzer = moduleAnalyzer
    }
}
