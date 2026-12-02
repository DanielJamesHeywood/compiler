import ArgumentParser
import SystemPackage
import LLVM

import Lexing
import Parsing
import SemanticAnalysis
import IRGeneration
import Tokens
import Syntax
import Semantics

@main
struct CompilerCommand: ParsableCommand {
    
    @Argument(
        help: ArgumentHelp("The paths to the source files.", valueName: "source-path"),
        completion: .file(extensions: ["source"]),
        transform: FilePath.init(_:)
    )
    var sourcePaths: [FilePath]
    
    @Option(
        name: [.short, .customLong("output")],
        help: ArgumentHelp(
            "The paths where the output files are written, as LLVM IR ('ll'), assembly ('s') or an object file ('o').",
            valueName: "path"
        ),
        completion: .file(extensions: ["ll", "s", "o"]),
        transform: FilePath.init(_:)
    )
    var outputPaths: [FilePath]
    
    @Option(help: "The target triple.")
    var triple = llvmDefaultTargetTriple
    
    func run() throws {
        precondition(
            sourcePaths.allSatisfy { path in path.extension == "source" },
            "The validated source paths do not all have extension \"source\""
        )
        llvmInitializeTargetInfos()
        llvmInitializeTargets()
        llvmInitializeTargetMachineCodes()
        llvmInitializeAssemblyPrinters()
        let target: LLVMTarget
        do {
            target = try LLVMTarget(from: triple)
        } catch {
            throw StringError("Failed to find a target for '\(triple)': \(error)")
        }
        let targetMachine = LLVMTargetMachine(target: target, triple: triple)
        let dataLayout = targetMachine.makeDataLayout()
        let pointerSize = dataLayout.pointerSize()
        guard pointerSize == 8 else {
            throw StringError("Expected '\(triple)' to have 64-bit pointers, but it has \(pointerSize * 8)-bit pointers")
        }
        let contentsOfSourceFiles = try sourcePaths.map { path in
            do {
                let descriptor = try FileDescriptor.open(path, .readOnly)
                return try descriptor.closeAfter {
                    var codeUnits = [] as [UInt8]
                    var isAtEnd = false
                    repeat {
#if os(Windows)
                        let rawFileSize = try descriptor.seek(offset: 0, from: .end)
                        try descriptor.seek(offset: Int64(codeUnits.count), from: .start)
#else
                        let rawFileSize = try descriptor.stat().size
#endif
                        guard let fileSize = Int(exactly: rawFileSize) else {
                            throw StringError("File is larger than \(Int.max) bytes")
                        }
                        if codeUnits.count < fileSize {
                            codeUnits.reserveCapacity(fileSize)
                            try codeUnits.append(addingCapacity: codeUnits.capacity - codeUnits.count) { span in
                                try span.withUnsafeMutableBufferPointer { buffer, initializedCount in
                                    initializedCount = try descriptor.read(into: UnsafeMutableRawBufferPointer(buffer))
                                    if initializedCount == 0 {
                                        isAtEnd = true
                                    }
                                }
                            }
                        } else {
                            isAtEnd = true
                        }
                    } while !isAtEnd
                    do throws(UTF8.ValidationError) {
                        return String(copying: try UTF8Span(validating: codeUnits.span))
                    } catch {
                        let message = switch error.kind {
                        case .invalidNonSurrogateCodePointByte:
                            "UTF-8 validation failed: Invalid non-surrogate code point byte"
                        case .overlongEncodingByte:
                            "UTF-8 validation failed: Overlong encoding byte"
                        case .surrogateCodePointByte:
                            "UTF-8 validation failed: Surrogate code point byte"
                        case .truncatedScalar:
                            "UTF-8 validation failed: Truncated scalar"
                        case .unexpectedContinuationByte:
                            "UTF-8 validation failed: Unexpected continuation byte"
                        default:
                            "UTF-8 validation failed"
                        }
                        throw StringError(message)
                    }
                }
            } catch {
                throw StringError("Failed to read '\(path)': \(error)")
            }
        }
        let tokenizedSourceFiles = try zip(sourcePaths, contentsOfSourceFiles).map { path, contents in
            try TokenizedSourceFile(lexing: contents, at: path)
        }
        let syntacticModules = try tokenizedSourceFiles.map { tokenizedSourceFile in
            try SyntacticModule(parsing: tokenizedSourceFile)
        }
        let semanticModule = try SemanticModule(analyzing: syntacticModules)
        let llvmModule = semanticModule.makeLLVMModule(triple: triple, dataLayout: dataLayout, in: LLVMContext())
        for path in outputPaths {
            do {
                switch path.extension {
                case "ll":
                    try llvmModule.writeIR(to: path)
                case "s":
                    try targetMachine.write(llvmModule, to: path, as: .assembly)
                case "o":
                    try targetMachine.write(llvmModule, to: path, as: .object)
                default:
                    preconditionFailure(
                        "The validated output path '\(path)' does not have extension \"ll\", \"s\" or \"o\""
                    )
                }
            } catch {
                throw StringError("Failed to write '\(path)': \(error)")
            }
        }
    }
    
    func validate() throws {
        for path in sourcePaths {
            guard let `extension` = path.extension else {
                throw ValidationError(
                    "Expected '\(path)' to have extension 'source', but it has no extension"
                )
            }
            guard `extension` == "source" else {
                throw ValidationError(
                    "Expected '\(path)' to have extension 'source', but it has extension '\(`extension`)'"
                )
            }
        }
        guard !outputPaths.isEmpty else {
            throw ValidationError("Expected at least one output path")
        }
        for path in outputPaths {
            guard let `extension` = path.extension else {
                throw ValidationError(
                    "Expected '\(path)' to have extension 'll', 's' or 'o', but it has no extension"
                )
            }
            guard ["ll", "s", "o"].contains(`extension`) else {
                throw ValidationError(
                    "Expected '\(path)' to have extension 'll', 's' or 'o', but it has extension '\(`extension`)'"
                )
            }
        }
    }
    
    static var configuration: CommandConfiguration {
        CommandConfiguration(
            commandName: "compiler",
            abstract: "Compiler for Daniel James Heywood's 3rd year project.",
            version: "1.0.0",
            helpNames: .long
        )
    }
}

struct StringError: Error, CustomStringConvertible {
    
    var message: String
    
    init(_ message: String) {
        self.message = message
    }
    
    var description: String { message }
}
