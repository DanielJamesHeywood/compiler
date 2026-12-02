import LLVM

import Syntax
import Semantics

extension SemanticModule {
    
    @inlinable
    public func makeLLVMModule(triple: String, dataLayout: LLVMDataLayout, in llvmContext: LLVMContext) -> LLVMModule {
        let generator = _LLVMModuleGenerator(triple: triple, dataLayout: dataLayout, in: llvmContext)
        for constant in constants where constant.accessLevel == .public && constant.isExternal {
            generator.defineLLVMGlobalVariable(for: constant)
        }
        for variable in variables where variable.accessLevel == .public && variable.isExternal {
            generator.defineLLVMGlobalVariable(for: variable)
        }
        for function in functions where function.accessLevel == .public && function.isExternal {
            generator.defineLLVMFunction(for: function)
        }
        return generator.takeLLVMModule()
    }
}
