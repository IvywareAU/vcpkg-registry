# Shared library only: LINKAGE.md in the repository explains why two static
# copies in one process are unsafe, and the install rules cover the shared build.
vcpkg_check_linkage(ONLY_DYNAMIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO IvywareAU/Msgcore
    REF "v${VERSION}"
    SHA512 1c9f63f60983bb2f3cace0dec6463ef405d147c2329d4fad62a2ecf10e238bf514236245407518fc0352b4fa553296674c5adbccb85ba24f2c576fe5796a5482
    HEAD_REF master
)

# DISABLE_PARALLEL_CONFIGURE: on Linux the configure step runs
# Platform/gen_wincompat.sh, which writes into the source tree.
vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    DISABLE_PARALLEL_CONFIGURE
    OPTIONS
        -DMSGCORE_BUILD_TESTS=OFF
        -DMSCS_BUILD_IOCP_TEST=OFF
        -DMSCS_BUILD_IOCP_EPOLL_TEST=OFF
    MAYBE_UNUSED_VARIABLES
        MSGCORE_BUILD_TESTS
        MSCS_BUILD_IOCP_TEST
        MSCS_BUILD_IOCP_EPOLL_TEST
)

vcpkg_cmake_install()
vcpkg_copy_pdbs()
vcpkg_cmake_config_fixup(PACKAGE_NAME msgcore CONFIG_PATH lib/cmake/Msgcore)

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
    "${CURRENT_PACKAGES_DIR}/share/licenses"
)

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE" "${SOURCE_PATH}/NOTICE")
