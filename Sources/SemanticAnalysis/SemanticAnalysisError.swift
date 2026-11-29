import SystemPackage

import Tokens

public struct SemanticAnalysisError: Hashable, Error {
    
    public enum Kind: Hashable, Sendable {
        case invalidRedeclaration(of: Identifier)
        case topLevelInitializer
        case typeDeclaredInProtocol
        case externalMemberDeclaration
        case initialValueDeclaredInProtocol
        case publicMemberDeclaredInPrivateProtocol
        case publicMemberDeclaredInPrivateStructure
        case nonExternalConstantWithNoInitialValue(named: Identifier)
        case nonExternalVariableWithNoInitialValue(named: Identifier)
        case nonExternalFunctionWithNoBody(named: Identifier)
        case initializerWithNoBodyInStructure
        case functionWithNoBodyInStructure(named: Identifier)
        case circularConformance(toProtocolNamed: Identifier)
        case circularInitialValue
        case protocolUsedAsStructure(named: Identifier)
        case structureUsedAsProtocol(named: Identifier)
        case undeclaredIdentifier(Identifier)
        case useOfInaccessibleProtocol(named: Identifier)
        case useOfInaccessibleStructure(named: Identifier)
    }
    
    public let kind: Kind
    
    public let location: SourceLocation?
    
    @inlinable
    internal init(_kind: Kind, at location: SourceLocation?) {
        self.kind = _kind
        self.location = location
    }
    
    @inlinable
    public static func invalidRedeclaration(
        of name: Identifier,
        at location: SourceLocation?
    ) -> SemanticAnalysisError {
        SemanticAnalysisError(_kind: .invalidRedeclaration(of: name), at: location)
    }
    
    @inlinable
    public static func topLevelInitializer(
        at location: SourceLocation?
    ) -> SemanticAnalysisError {
        SemanticAnalysisError(_kind: .topLevelInitializer, at: location)
    }
    
    @inlinable
    public static func typeDeclaredInProtocol(
        at location: SourceLocation?
    ) -> SemanticAnalysisError {
        SemanticAnalysisError(_kind: .typeDeclaredInProtocol, at: location)
    }
    
    @inlinable
    public static func externalMemberDeclaration(
        at location: SourceLocation?
    ) -> SemanticAnalysisError {
        SemanticAnalysisError(_kind: .externalMemberDeclaration, at: location)
    }
    
    @inlinable
    public static func initialValueDeclaredInProtocol(
        at location: SourceLocation?
    ) -> SemanticAnalysisError {
        SemanticAnalysisError(_kind: .initialValueDeclaredInProtocol, at: location)
    }
    
    @inlinable
    public static func publicMemberDeclaredInPrivateProtocol(
        at location: SourceLocation?
    ) -> SemanticAnalysisError {
        SemanticAnalysisError(_kind: .publicMemberDeclaredInPrivateProtocol, at: location)
    }
    
    @inlinable
    public static func publicMemberDeclaredInPrivateStructure(
        at location: SourceLocation?
    ) -> SemanticAnalysisError {
        SemanticAnalysisError(_kind: .publicMemberDeclaredInPrivateStructure, at: location)
    }
    
    @inlinable
    public static func nonExternalConstantWithNoInitialValue(
        named name: Identifier,
        at location: SourceLocation?
    ) -> SemanticAnalysisError {
        SemanticAnalysisError(_kind: .nonExternalConstantWithNoInitialValue(named: name), at: location)
    }
    
    @inlinable
    public static func nonExternalVariableWithNoInitialValue(
        named name: Identifier,
        at location: SourceLocation?
    ) -> SemanticAnalysisError {
        SemanticAnalysisError(_kind: .nonExternalVariableWithNoInitialValue(named: name), at: location)
    }
    
    @inlinable
    public static func nonExternalFunctionWithNoBody(
        named name: Identifier,
        at location: SourceLocation?
    ) -> SemanticAnalysisError {
        SemanticAnalysisError(_kind: .nonExternalFunctionWithNoBody(named: name), at: location)
    }
    
    @inlinable
    public static func initializerWithNoBodyInStructure(
        at location: SourceLocation?
    ) -> SemanticAnalysisError {
        SemanticAnalysisError(_kind: .initializerWithNoBodyInStructure, at: location)
    }
    
    @inlinable
    public static func functionWithNoBodyInStructure(
        named name: Identifier,
        at location: SourceLocation?
    ) -> SemanticAnalysisError {
        SemanticAnalysisError(_kind: .functionWithNoBodyInStructure(named: name), at: location)
    }
    
    @inlinable
    public static func circularConformance(
        toProtocolNamed name: Identifier,
        at location: SourceLocation?
    ) -> SemanticAnalysisError {
        SemanticAnalysisError(_kind: .circularConformance(toProtocolNamed: name), at: location)
    }
    
    @inlinable
    public static func circularInitialValue(
        at location: SourceLocation?
    ) -> SemanticAnalysisError {
        SemanticAnalysisError(_kind: .circularInitialValue, at: location)
    }
    
    @inlinable
    public static func protocolUsedAsStructure(
        named name: Identifier,
        at location: SourceLocation?
    ) -> SemanticAnalysisError {
        SemanticAnalysisError(_kind: .protocolUsedAsStructure(named: name), at: location)
    }
    
    @inlinable
    public static func structureUsedAsProtocol(
        named name: Identifier,
        at location: SourceLocation?
    ) -> SemanticAnalysisError {
        SemanticAnalysisError(_kind: .structureUsedAsProtocol(named: name), at: location)
    }
    
    @inlinable
    public static func undeclaredIdentifier(
        _ name: Identifier,
        at location: SourceLocation?
    ) -> SemanticAnalysisError {
        SemanticAnalysisError(_kind: .undeclaredIdentifier(name), at: location)
    }
    
    @inlinable
    public static func useOfInaccessibleProtocol(
        named name: Identifier,
        at location: SourceLocation?
    ) -> SemanticAnalysisError {
        SemanticAnalysisError(_kind: .useOfInaccessibleProtocol(named: name), at: location)
    }
    
    @inlinable
    public static func useOfInaccessibleStructure(
        named name: Identifier,
        at location: SourceLocation?
    ) -> SemanticAnalysisError {
        SemanticAnalysisError(_kind: .useOfInaccessibleStructure(named: name), at: location)
    }
}

extension SemanticAnalysisError: CustomStringConvertible {
    
    @inlinable
    public var description: String {
        let kindDescription = switch kind {
        case let .invalidRedeclaration(of: name):
            "Invalid redeclaration of '\(name)'"
        case .topLevelInitializer:
            "Top-level initializer"
        case .typeDeclaredInProtocol:
            "Type declared in protocol"
        case .externalMemberDeclaration:
            "External member declaration"
        case .initialValueDeclaredInProtocol:
            "Initial value declared in protocol"
        case .publicMemberDeclaredInPrivateProtocol:
            "Public member declared in private protocol"
        case .publicMemberDeclaredInPrivateStructure:
            "Public member declared in private structure"
        case let .nonExternalConstantWithNoInitialValue(named: name):
            "Non-external constant '\(name)' with no initial value"
        case let .nonExternalVariableWithNoInitialValue(named: name):
            "Non-external variable '\(name)' with no initial value"
        case let .nonExternalFunctionWithNoBody(named: name):
            "Non-external function '\(name)' with no body"
        case .initializerWithNoBodyInStructure:
            "Initializer with no body in structure"
        case let .functionWithNoBodyInStructure(named: name):
            "Function '\(name)' with no body in structure"
        case let .circularConformance(toProtocolNamed: name):
            "Circular conformance to '\(name)'"
        case .circularInitialValue:
            "Circular initial value"
        case let .protocolUsedAsStructure(named: name):
            "Protocol '\(name)' used as structure"
        case let .structureUsedAsProtocol(named: name):
            "Structure '\(name)' used as protocol"
        case let .undeclaredIdentifier(name):
            "Undeclared identifier '\(name)'"
        case let .useOfInaccessibleProtocol(named: name):
            "Use of inaccessible protocol '\(name)'"
        case let .useOfInaccessibleStructure(named: name):
            "Use of inaccessible structure '\(name)'"
        }
        return if let location {
            "\(kindDescription) at line \(location.line), column \(location.column) in \(location.path)"
        } else { kindDescription }
    }
}

extension SemanticAnalysisError: CustomDebugStringConvertible {
    
    @inlinable
    public var debugDescription: String {
        let kindDescription = String(reflecting: kind)
        let locationDescription = String(reflecting: location)
        return "SemanticAnalysis.SemanticAnalysisError(kind: \(kindDescription), location: \(locationDescription))"
    }
}
