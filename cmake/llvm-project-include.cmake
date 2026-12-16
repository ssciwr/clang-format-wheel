# Injected into the LLVM configure step via CMAKE_PROJECT_LLVM_INCLUDE.
#
# clangBasic lists LLVMFrontendOpenMP as a link component, which transitively
# drags in LLVMCore, LLVMAnalysis, LLVMTransformUtils, LLVMScalarOpts,
# LLVMDebugInfo*, LLVMObjectYAML, ... None of these end up in the statically
# linked clang-format binary (the linker never pulls in a single object from
# them), but they still have to be compiled because clang-format links against
# them. Removing this link edge reduces the number of compiled files by ~2/3
# and produces a byte-identical clang-format executable.
#
# The OpenMP tablegen'd headers that clangBasic includes are still generated,
# since they are an explicit build dependency (omp_gen) and not a link one.
#
# If a future LLVM release really does need symbols from LLVMFrontendOpenMP,
# this will show up as an undefined reference when linking clang-format.

function(drop_unused_openmp_dependency)
  foreach(prop LINK_LIBRARIES INTERFACE_LINK_LIBRARIES)
    get_target_property(libs clangBasic ${prop})
    list(REMOVE_ITEM libs LLVMFrontendOpenMP)
    set_target_properties(clangBasic PROPERTIES ${prop} "${libs}")
  endforeach()
endfunction()

# Run at the end of the top-level LLVM CMakeLists.txt, i.e. after all targets exist
cmake_language(DEFER CALL drop_unused_openmp_dependency)
