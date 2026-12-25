# Installs ivyware-targetcore (and with it ivyware-msgcore) from this registry the
# way a user does, then builds and runs the consumer program of that release.
#
#   cmake -DTRIPLET=x64-windows -P test/check.cmake
#
# Needs git and the VCPKG_ROOT environment variable. The registry is read from the
# last commit, so commit port and version changes first. Output goes to
# out/<triplet>, which is deleted at the start of each run.
cmake_minimum_required(VERSION 3.24)

if(NOT TRIPLET)
    message(FATAL_ERROR "Pass -DTRIPLET=<triplet> before -P.")
endif()
if(NOT DEFINED ENV{VCPKG_ROOT})
    message(FATAL_ERROR "Set VCPKG_ROOT to the vcpkg folder.")
endif()
file(TO_CMAKE_PATH "$ENV{VCPKG_ROOT}" vcpkg_root)
find_program(vcpkg vcpkg PATHS "${vcpkg_root}" NO_DEFAULT_PATH REQUIRED)
find_program(git git REQUIRED)

get_filename_component(registry "${CMAKE_CURRENT_LIST_DIR}/.." ABSOLUTE)
set(out "${registry}/out/${TRIPLET}")

function(run)
    execute_process(COMMAND ${ARGV} COMMAND_ECHO STDOUT RESULT_VARIABLE result)
    if(NOT result EQUAL 0)
        message(FATAL_ERROR "Failed (${result}): ${ARGV}")
    endif()
endfunction()

function(git_output var)
    execute_process(COMMAND "${git}" -C "${registry}" ${ARGN}
        OUTPUT_VARIABLE text OUTPUT_STRIP_TRAILING_WHITESPACE COMMAND_ERROR_IS_FATAL ANY)
    set(${var} "${text}" PARENT_SCOPE)
endfunction()

git_output(uncommitted status --porcelain -- ports versions)
if(uncommitted)
    message(FATAL_ERROR "Commit these first; only committed ports are tested:\n${uncommitted}")
endif()
git_output(registry_commit rev-parse HEAD)
file(STRINGS "${CMAKE_CURRENT_LIST_DIR}/vcpkg-commit.txt" vcpkg_commit LIMIT_COUNT 1)
file(READ "${registry}/ports/ivyware-targetcore/vcpkg.json" manifest)
string(JSON version GET "${manifest}" version)

# file:///home/... on Linux, file:///D:/... on Windows.
string(REGEX REPLACE "^/" "" registry_path "${registry}")

file(REMOVE_RECURSE "${out}")
file(WRITE "${out}/app/vcpkg.json" "{ \"dependencies\": [ \"ivyware-targetcore\" ] }\n")
file(WRITE "${out}/app/vcpkg-configuration.json" "{
  \"default-registry\": { \"kind\": \"builtin\", \"baseline\": \"${vcpkg_commit}\" },
  \"registries\": [
    {
      \"kind\": \"git\",
      \"repository\": \"file:///${registry_path}\",
      \"baseline\": \"${registry_commit}\",
      \"packages\": [ \"ivyware-*\" ]
    }
  ]
}
")

run("${vcpkg}" install --triplet "${TRIPLET}"
    "--x-manifest-root=${out}/app" "--x-install-root=${out}/installed")
run("${git}" clone --quiet --depth 1 --branch "v${version}"
    -c advice.detachedHead=false https://github.com/IvywareAU/Targetcore "${out}/targetcore")

set(platform "")
if(TRIPLET MATCHES "^x86-windows")
    set(platform -A Win32)
elseif(TRIPLET MATCHES "^x64-windows")
    set(platform -A x64)
endif()
set(configs Debug Release)
if(TRIPLET MATCHES "-release$")
    set(configs Release)
endif()

foreach(config IN LISTS configs)
    set(build "${out}/build-${config}")
    run("${CMAKE_COMMAND}" -S "${CMAKE_CURRENT_LIST_DIR}/consumer" -B "${build}" ${platform}
        "-DCMAKE_BUILD_TYPE=${config}"
        "-DCMAKE_TOOLCHAIN_FILE=${vcpkg_root}/scripts/buildsystems/vcpkg.cmake"
        -DVCPKG_MANIFEST_MODE=OFF
        "-DVCPKG_INSTALLED_DIR=${out}/installed"
        "-DVCPKG_TARGET_TRIPLET=${TRIPLET}"
        "-DCONSUMER_SOURCE=${out}/targetcore/install-check/consumer.c")
    run("${CMAKE_COMMAND}" --build "${build}" --config "${config}")
    find_program(consumer_${config} consumer
        PATHS "${build}" "${build}/${config}" NO_DEFAULT_PATH REQUIRED)
    execute_process(COMMAND "${consumer_${config}}" WORKING_DIRECTORY "${build}" TIMEOUT 300
        RESULT_VARIABLE result OUTPUT_VARIABLE log ECHO_OUTPUT_VARIABLE)
    if(NOT result EQUAL 0 OR NOT log MATCHES "INSTALL TREE CONSUMER OK")
        message(FATAL_ERROR "${TRIPLET} ${config}: the consumer failed (${result})")
    endif()
    list(APPEND passed "${TRIPLET} ${config}: Targetcore ${version} consumer passed")
endforeach()

list(JOIN passed "\n" passed)
message(STATUS "Result\n${passed}")
