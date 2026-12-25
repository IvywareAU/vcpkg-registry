# Maintaining the registry

`ports/` holds one folder per package. `versions/` lists every published version with the Git tree
hash of its port folder. Never edit or remove an entry that has been published: users' projects
refer to it. `.gitattributes` keeps the files LF on Windows, because the hashes depend on it.

## Create the repository (once)

The example in `README.md` needs a real commit of this repository, which does not exist before the
first commit. So make two commits: everything first, then `README.md` with `REGISTRY_FIRST_COMMIT`
replaced by the hash of the first commit. Then delete this section.

## Update to a new release

The library's release tag must exist first. For a new Msgcore, update both ports in one change.

1. In the port's `vcpkg.json`, set `version`, and delete `port-version` if it is there.
2. In its `portfile.cmake`, replace the `SHA512` value with `0`. For a new Msgcore, also change the
   Msgcore `REF` and `SHA512` in `ports/ivyware-targetcore/portfile.cmake`, and the `version>=` in
   its `vcpkg.json`.
3. Install from the folder. vcpkg stops and prints the real hash; paste it in and repeat until the
   install succeeds:

   ```
   vcpkg install ivyware-targetcore --overlay-ports=./ports
   ```

   The copy of vcpkg inside Visual Studio cannot run this command. Use a separate clone of
   [microsoft/vcpkg](https://github.com/microsoft/vcpkg).
4. Commit `ports/`, then update the version database and commit `versions/`:

   ```
   vcpkg --x-builtin-ports-root=./ports --x-builtin-registry-versions-dir=./versions x-add-version --all --verbose
   ```

5. Open a pull request. Merge it when the checks pass.

If only the port files change and the library version stays the same, add or raise `"port-version"`
in `vcpkg.json` instead of steps 1 to 3.

## Checks

The `ports` workflow runs on every pull request and every push to `master`:

- **version database**: `versions/` matches `ports/`, and both ports use the same Msgcore release.
- **One job per triplet**: installs both packages from this registry as a user would, then builds
  and runs the `install-check` consumer of that Targetcore release, in Debug and Release
  (`x64-windows-release` has Release only).

Run a triplet job on your own computer, after committing, with `VCPKG_ROOT` set:

```
cmake -DTRIPLET=x64-windows -P test/check.cmake
```

`test/vcpkg-commit.txt` is the microsoft/vcpkg commit the checks use, for vcpkg itself and for
OpenSSL and liburing. Replace it with a newer commit now and then.

## x86 Windows

Targetcore 4.0.2 does not link with its OpenSSL backend on x86 Windows, so the port uses the CNG
backend there. When a release contains the fix
([Targetcore pull request 11](https://github.com/IvywareAU/Targetcore/pull/11)), remove the x86
block from `portfile.cmake` and the `platform` limit on `openssl` from `vcpkg.json`.
