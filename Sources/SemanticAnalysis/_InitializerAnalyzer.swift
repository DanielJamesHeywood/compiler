import Syntax
import Semantics

@usableFromInline
internal final class _InitializerAnalyzer {
    
    @usableFromInline
    internal let _syntacticInitializer: SyntacticDeclaration
    
    @usableFromInline
    internal weak let _moduleAnalyzer: _ModuleAnalyzer?
    
    @usableFromInline
    internal var _semanticInitializer: SemanticInitializer?
    
    @inlinable
    internal init(for syntacticInitializer: SyntacticDeclaration, in moduleAnalyzer: _ModuleAnalyzer) {
        guard case .initializer = syntacticInitializer.kind else {
            preconditionFailure("The declaration is not an initializer declaration")
        }
        self._syntacticInitializer = syntacticInitializer
        self._moduleAnalyzer = moduleAnalyzer
    }
}
