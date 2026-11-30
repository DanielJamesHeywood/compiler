@usableFromInline
internal final class _ArgumentMatcher {
    
    @usableFromInline
    internal struct _Position: Hashable {
        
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
    internal var _unmatchablePositions = [] as Set<_Position>
    
    @inlinable
    internal init(passing arguments: [SemanticArgument], for parameters: [SemanticParameter]) {
        self._arguments = arguments
        self._parameters = parameters
    }
    
    @inlinable
    internal var canMatchArgumentsUnambiguously: Bool {
        var argumentIndex = _arguments.startIndex
        for (parameterIndex, parameter) in _parameters.enumerated() {
            let canPassArgument = argumentIndex < _arguments.endIndex
                && _arguments[argumentIndex].label == parameter._argumentLabel
                && _canMatch(argumentsFrom: argumentIndex + 1, toParametersFrom: parameterIndex + 1)
            let canOmitArgument = parameter.defaultValue != nil
                && _canMatch(argumentsFrom: argumentIndex, toParametersFrom: parameterIndex + 1)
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
                && _canMatch(argumentsFrom: argumentIndex + 1, toParametersFrom: parameterIndex + 1)
            let canOmitArgument = parameter.defaultValue != nil
                && _canMatch(argumentsFrom: argumentIndex, toParametersFrom: parameterIndex + 1)
            if canPassArgument && !canOmitArgument {
                parameterValues.append(_arguments[argumentIndex].value)
                argumentIndex += 1
            } else if !canPassArgument && canOmitArgument {
                parameterValues.append(parameter.defaultValue.unsafelyUnwrapped)
            } else {
                preconditionFailure("The arguments cannot be matched unambiguously to the parameters")
            }
        }
        precondition(
            argumentIndex == _arguments.endIndex,
            "The arguments cannot be matched unambiguously to the parameters"
        )
        return parameterValues
    }
    
    @inlinable
    internal func _canMatch(argumentsFrom argumentIndex: Int, toParametersFrom parameterIndex: Int) -> Bool {
        precondition(
            argumentIndex <= _arguments.endIndex,
            "Expected an argument index of at most \(_arguments.endIndex), but got \(argumentIndex)"
        )
        precondition(
            parameterIndex <= _parameters.endIndex,
            "Expected a parameter index of at most \(_parameters.endIndex), but got \(parameterIndex)"
        )
        let position = _Position(argumentIndex: argumentIndex, parameterIndex: parameterIndex)
        guard !_unmatchablePositions.contains(position) else {
            return false
        }
        let canMatch = if parameterIndex < _parameters.endIndex {
            argumentIndex < _arguments.endIndex
                && _arguments[argumentIndex].label == _parameters[parameterIndex]._argumentLabel
                && _canMatch(argumentsFrom: argumentIndex + 1, toParametersFrom: parameterIndex + 1)
                || _parameters[parameterIndex].defaultValue != nil
                && _canMatch(argumentsFrom: argumentIndex, toParametersFrom: parameterIndex + 1)
        } else { argumentIndex == _arguments.endIndex }
        if !canMatch {
            _unmatchablePositions.insert(position)
        }
        return canMatch
    }
}
