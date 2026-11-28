import Syntax
import Semantics

@usableFromInline
internal final class _VariableAnalyzer {
    
    @usableFromInline
    internal let _syntacticVariable: SyntacticDeclaration
    
    @usableFromInline
    internal weak let _moduleAnalyzer: _ModuleAnalyzer?
    
    @usableFromInline
    internal var _semanticVariable: SemanticVariable?
    
    @inlinable
    internal init(for syntacticVariable: SyntacticDeclaration, in moduleAnalyzer: _ModuleAnalyzer) {
        guard case .variable = syntacticVariable.kind else {
            preconditionFailure("The declaration is not a variable")
        }
        self._syntacticVariable = syntacticVariable
        self._moduleAnalyzer = moduleAnalyzer
    }
}
