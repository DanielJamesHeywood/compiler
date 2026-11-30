@usableFromInline
internal final class _ArgumentMatcher {
    
    @usableFromInline
    internal struct IndexPair: Hashable {
        
        @usableFromInline
        internal let argumentIndex: Int
        
        @usableFromInline
        internal let parameterIndex: Int
        
        @inlinable
        internal init(argumentIndex: Int, parameterIndex: Int) {
            precondition(argumentIndex >= 0, "Expected an argument index of at least 0, but got \(argumentIndex)")
            precondition(parameterIndex >= 0, "Expected a parameter index of at least 0, but got \(parameterIndex)")
            self.argumentIndex = argumentIndex
            self.parameterIndex = parameterIndex
        }
    }
    
    @usableFromInline
    internal let _arguments: [SemanticArgument]
    
    @usableFromInline
    internal let _parameters: [SemanticParameter]
    
    @usableFromInline
    internal var _unpassableIndexPairs = [] as Set<IndexPair>
    
    @inlinable
    internal init(passing arguments: [SemanticArgument], for parameters: [SemanticParameter]) {
        self._arguments = arguments
        self._parameters = parameters
    }
    
    @inlinable
    internal var canPassUnambiguously: Bool {
        var argumentIndex = _arguments.startIndex
        for (parameterIndex, parameter) in _parameters.enumerated() {
            let canPassArgument = argumentIndex < _arguments.endIndex
                && _arguments[argumentIndex].label == parameter._argumentLabel
                && _canPass(argumentsFrom: argumentIndex + 1, forParametersFrom: parameterIndex + 1)
            let canOmitArgument = parameter.defaultValue != nil
                && _canPass(argumentsFrom: argumentIndex, forParametersFrom: parameterIndex + 1)
            guard canPassArgument != canOmitArgument else {
                return false
            }
            if canPassArgument {
                argumentIndex += 1
            }
        }
        return argumentIndex == _arguments.endIndex
    }
    
    @inlinable
    internal var parameterValues: [SemanticExpression] {
        var parameterValues = [] as [SemanticExpression]
        var argumentIndex = _arguments.startIndex
        for (parameterIndex, parameter) in _parameters.enumerated() {
            let canPassArgument = argumentIndex < _arguments.endIndex
                && _arguments[argumentIndex].label == parameter._argumentLabel
                && _canPass(argumentsFrom: argumentIndex + 1, forParametersFrom: parameterIndex + 1)
            let canOmitArgument = parameter.defaultValue != nil
                && _canPass(argumentsFrom: argumentIndex, forParametersFrom: parameterIndex + 1)
            let parameterValue: SemanticExpression
            if canPassArgument && !canOmitArgument {
                parameterValue = _arguments[argumentIndex].value
                argumentIndex += 1
            } else if !canPassArgument && canOmitArgument {
                parameterValue = parameter.defaultValue.unsafelyUnwrapped
            } else {
                preconditionFailure("The arguments cannot be passed unambiguously for the parameters")
            }
            parameterValues.append(parameterValue)
        }
        precondition(
            argumentIndex == _arguments.endIndex,
            "The arguments cannot be passed unambiguously for the parameters"
        )
        return parameterValues
    }
    
    @inlinable
    internal func _canPass(argumentsFrom argumentIndex: Int, forParametersFrom parameterIndex: Int) -> Bool {
        precondition(
            argumentIndex <= _arguments.endIndex,
            "Expected an argument index of at most \(_arguments.endIndex), but got \(argumentIndex)"
        )
        precondition(
            parameterIndex <= _parameters.endIndex,
            "Expected a parameter index of at most \(_parameters.endIndex), but got \(parameterIndex)"
        )
        let indexPair = IndexPair(argumentIndex: argumentIndex, parameterIndex: parameterIndex)
        guard !_unpassableIndexPairs.contains(indexPair) else {
            return false
        }
        let canPass = if parameterIndex < _parameters.endIndex {
            argumentIndex < _arguments.endIndex
                && _arguments[argumentIndex].label == _parameters[parameterIndex]._argumentLabel
                && _canPass(argumentsFrom: argumentIndex + 1, forParametersFrom: parameterIndex + 1)
                || _parameters[parameterIndex].defaultValue != nil
                && _canPass(argumentsFrom: argumentIndex, forParametersFrom: parameterIndex + 1)
        } else { argumentIndex == _arguments.endIndex }
        if !canPass {
            _unpassableIndexPairs.insert(indexPair)
        }
        return canPass
    }
}
