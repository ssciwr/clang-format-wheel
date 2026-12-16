# Remove LLVMFrontendOpenMP from clangBasic link components.
#
# This reduces the number of files we need to compile by ~2/3 without
# changing the resulting clang-format executable, as clang-format links
# LLVMFrontendOpenMP but doesn't use any symbols from it.
#
# If a future LLVM release really does need symbols from LLVMFrontendOpenMP,
# this will show up as an undefined reference when linking clang-format in CI.

function(drop_unused_openmp_dependency)
  foreach(prop LINK_LIBRARIES INTERFACE_LINK_LIBRARIES)
    get_target_property(libs clangBasic ${prop})
    list(REMOVE_ITEM libs LLVMFrontendOpenMP)
    set_target_properties(clangBasic PROPERTIES ${prop} "${libs}")
  endforeach()
endfunction()

# run at the end of the top-level LLVM CMakeLists.txt, i.e. after all targets exist
cmake_language(DEFER CALL drop_unused_openmp_dependency)
