import Syntax

@usableFromInline
internal enum _PropertyAnalyzer {
    case constantAnalyzer(_ConstantAnalyzer)
    case variableAnalyzer(_VariableAnalyzer)
}

extension _PropertyAnalyzer {
    
    @inlinable
    internal init(for syntacticDeclaration: SyntacticDeclaration, in moduleAnalyzer: _ModuleAnalyzer) {
        self = switch syntacticDeclaration.kind {
        case .constant:
            .constantAnalyzer(_ConstantAnalyzer(for: syntacticDeclaration, in: moduleAnalyzer))
        case .variable:
            .variableAnalyzer(_VariableAnalyzer(for: syntacticDeclaration, in: moduleAnalyzer))
        default:
            preconditionFailure("The declaration is not a property")
        }
    }
}
