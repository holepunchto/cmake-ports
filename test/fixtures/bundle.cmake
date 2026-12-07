# Commits the contents of a directory to a fresh repository on `main`, tags it
# `v1.0.0`, and writes it to a Git bundle, so fixtures can declare ports without
# touching the network.
function(create_bundle source bundle)
  cmake_path(GET bundle STEM stem)

  set(repo "${CMAKE_CURRENT_BINARY_DIR}/bundles/${stem}")

  file(REMOVE_RECURSE "${repo}")
  file(COPY "${source}/" DESTINATION "${repo}")

  set(git
    git
      -C "${repo}"
      -c user.name=cmake-ports
      -c user.email=cmake-ports@example.com
      -c commit.gpgsign=false
      -c tag.gpgsign=false
      -c core.autocrlf=false
  )

  execute_process(COMMAND ${git} init --quiet --initial-branch=main COMMAND_ERROR_IS_FATAL ANY)

  execute_process(COMMAND ${git} add . COMMAND_ERROR_IS_FATAL ANY)
  execute_process(COMMAND ${git} commit --quiet --message "Initial commit" COMMAND_ERROR_IS_FATAL ANY)
  execute_process(COMMAND ${git} tag v1.0.0 COMMAND_ERROR_IS_FATAL ANY)
  execute_process(COMMAND ${git} bundle create "${bundle}" --all ERROR_QUIET COMMAND_ERROR_IS_FATAL ANY)
endfunction()
