# Ivyware vcpkg registry

This registry lets [vcpkg](https://vcpkg.io) download and build two Ivyware libraries for C and C++:

| Package | What it is | CMake target |
| --- | --- | --- |
| `ivyware-msgcore` | [Msgcore](https://github.com/IvywareAU/Msgcore): a hierarchical data store with named, typed fields, saved and loaded as one binary file | `Msgcore::msgcore` |
| `ivyware-targetcore` | [Targetcore](https://github.com/IvywareAU/Targetcore): peer-to-peer messaging between threads, processes and machines. Installs `ivyware-msgcore` too | `Targetcore::targetcore` |

Both provide a flat C API. The current versions are in [`versions/baseline.json`](versions/baseline.json).

## Install

You need vcpkg, Git, and a C++ compiler. The steps use Targetcore; for Msgcore alone, use the
Msgcore names from the table.

**1.** In your project folder, list the package in `vcpkg.json`:

```json
{
  "dependencies": [ "ivyware-targetcore" ]
}
```

**2.** Beside it, create `vcpkg-configuration.json`, which tells vcpkg where the package is:

```json
{
  "default-registry": {
    "kind": "builtin",
    "baseline": "93b43bed9b476f9a4d0b49137cb3f419073f2dfe"
  },
  "registries": [
    {
      "kind": "git",
      "repository": "https://github.com/IvywareAU/vcpkg-registry",
      "baseline": "516bc7457c1c95b93329e0464433f70f9f587cea",
      "packages": [ "ivyware-*" ]
    }
  ]
}
```

**3.** Move both `baseline` commits to the latest ones:

```
vcpkg x-update-baseline
```

The commits fix the versions you get, so keep this file in source control. Run the command again
whenever you want newer versions.

**4.** Use the library in `CMakeLists.txt`:

```cmake
find_package(Targetcore CONFIG REQUIRED)
target_link_libraries(app PRIVATE Targetcore::targetcore)
```

**5.** Configure with the vcpkg toolchain file. The first run downloads and builds the packages.

Windows (PowerShell):

```powershell
cmake -B build -DCMAKE_TOOLCHAIN_FILE="$env:VCPKG_ROOT\scripts\buildsystems\vcpkg.cmake"
cmake --build build
```

Linux:

```sh
cmake -B build -DCMAKE_TOOLCHAIN_FILE="$VCPKG_ROOT/scripts/buildsystems/vcpkg.cmake"
cmake --build build
```

`VCPKG_ROOT` is the folder vcpkg is in.

## Supported platforms

| Platform | Triplets |
| --- | --- |
| Windows x64 | `x64-windows`, `x64-windows-static-md`, `x64-windows-release` |
| Windows x86 | `x86-windows` |
| Linux x64 | `x64-linux` |

The libraries are always built as shared libraries (DLLs on Windows), so ship them with your
program. Triplets that use the static Microsoft runtime, such as `x64-windows-static`, are not
supported.

## Help

Report a problem with installing at
[this repository's issues](https://github.com/IvywareAU/vcpkg-registry/issues), and a problem with
a library in its own repository. To change a port, see [MAINTAINING.md](MAINTAINING.md).

The files here are under the [Apache License 2.0](LICENSE), as are both libraries.
