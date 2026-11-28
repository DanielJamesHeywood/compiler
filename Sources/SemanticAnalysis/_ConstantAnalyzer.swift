import Syntax
import Semantics

@usableFromInline
internal final class _ConstantAnalyzer {
    
    @usableFromInline
    internal let _syntacticConstant: SyntacticDeclaration
    
    @usableFromInline
    internal weak let _moduleAnalyzer: _ModuleAnalyzer?
    
    @usableFromInline
    internal var _semanticConstant: SemanticConstant?
    
    @inlinable
    internal init(for syntacticConstant: SyntacticDeclaration, in moduleAnalyzer: _ModuleAnalyzer) {
        guard case .constant = syntacticConstant.kind else {
            preconditionFailure("The declaration is not a constant")
        }
        self._syntacticConstant = syntacticConstant
        self._moduleAnalyzer = moduleAnalyzer
    }
}
