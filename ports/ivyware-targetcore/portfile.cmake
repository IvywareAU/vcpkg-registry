# Shared library only, as ivyware-msgcore.
vcpkg_check_linkage(ONLY_DYNAMIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO IvywareAU/Targetcore
    REF "v${VERSION}"
    SHA512 5f3d7501c621e5c20c935fc9115fb82938a5543abfc93b1602ce16fed00136edf4137c1b565ca26846d3732af440c4eca3a771d6924bca4a7e7d40844e0a9f1f
    HEAD_REF master
)

# Targetcore compiles against Msgcore's private C++ headers and its Platform
# shim, which Msgcore does not install, and links the installed ivyware-msgcore.
# This tag must be the version of the ivyware-msgcore port: Targetcore's
# configure step compares the two and stops if they differ.
vcpkg_from_github(
    OUT_SOURCE_PATH MSGCORE_SOURCE_PATH
    REPO IvywareAU/Msgcore
    REF v5.0.1
    SHA512 1c9f63f60983bb2f3cace0dec6463ef405d147c2329d4fad62a2ecf10e238bf514236245407518fc0352b4fa553296674c5adbccb85ba24f2c576fe5796a5482
    HEAD_REF master
)

set(OPTIONS "")
if(VCPKG_TARGET_IS_LINUX)
    vcpkg_find_acquire_program(PKGCONFIG)
    list(APPEND OPTIONS "-DPKG_CONFIG_EXECUTABLE=${PKGCONFIG}")
endif()

# DISABLE_PARALLEL_CONFIGURE: on Linux the configure step runs Msgcore's
# Platform/gen_wincompat.sh, which writes into the Msgcore source tree.
vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    DISABLE_PARALLEL_CONFIGURE
    OPTIONS
        ${OPTIONS}
        "-DMSGCORE_SOURCE_DIR=${MSGCORE_SOURCE_PATH}"
        -DTARGETCORE_BUILD_TESTS=OFF
        -DTARGETCORE_FIND_OPENSSL=ON
        -DCMAKE_DISABLE_FIND_PACKAGE_Python3=ON
    MAYBE_UNUSED_VARIABLES
        TARGETCORE_FIND_OPENSSL
        CMAKE_DISABLE_FIND_PACKAGE_Python3
)

vcpkg_cmake_install()
vcpkg_copy_pdbs()
vcpkg_cmake_config_fixup(PACKAGE_NAME targetcore CONFIG_PATH lib/cmake/Targetcore)

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
    "${CURRENT_PACKAGES_DIR}/share/licenses"
)

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE" "${SOURCE_PATH}/NOTICE")
