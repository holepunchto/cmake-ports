string(REPLACE "$<SEMICOLON>" ";" files "${FILES}")

file(MAKE_DIRECTORY "${DESTINATION}")

foreach(file IN LISTS files)
  file(COPY "${file}" DESTINATION "${DESTINATION}")
endforeach()
