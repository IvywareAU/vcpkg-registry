# Maintaining the registry

`ports/` holds one folder per package. `versions/` lists every published version with the Git tree
hash of its port folder. Never edit or remove an entry that has been published: users' projects
refer to it. `.gitattributes` keeps the files LF on Windows, because the hashes depend on it.

## Update to a new release

This happens by itself. When Msgcore or Targetcore publishes a release, its release workflow starts
[`update.yml`](.github/workflows/update.yml) here, which opens a pull request from a `release/`
branch. The checks run on it, and when all of them pass it merges. When one fails, the pull request
stays open: push the fix to its branch, and it merges once the checks pass.

To start it by hand, run the `update` workflow from the Actions tab with the library and version, or
make the same commits on your own computer. The release's tag must exist, and `VCPKG_ROOT` must be a
separate clone of [microsoft/vcpkg](https://github.com/microsoft/vcpkg), because the copy inside
Visual Studio cannot update the version database:

```
python tools/update.py targetcore 4.2.0
```

A Msgcore release changes both ports, since `ivyware-targetcore` builds against the same Msgcore
source. Merge release updates with a merge commit, never a squash or a rebase: the example in
`README.md` names a commit of the branch.

The workflow signs in as the Ivyware release app, a GitHub App, through the organization variable
`RELEASE_APP_CLIENT_ID` and secret `RELEASE_APP_PRIVATE_KEY`.

## Change a port without a new release

Edit the port and add or raise `"port-version"` in its `vcpkg.json`. Commit `ports/`, then update the
version database and commit `versions/`:

```
vcpkg --x-builtin-ports-root=./ports --x-builtin-registry-versions-dir=./versions x-add-version --all --verbose
```

Open a pull request, and merge it when the checks pass.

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
