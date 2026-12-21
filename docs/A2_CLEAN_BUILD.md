# A2 clean build and offline verification

On 2026-12-21, the integration image was built with
`DOCKER_BUILDKIT=0 docker build --no-cache -f docker/Dockerfile --target integration -t dynetkat-a2:clean-local .`
on the development host, Linux amd64. The build fetched dependencies and
compiled Lean 4.19.0 from the checked-in package manifests inside Docker.
No host Lake directories were mounted. The base image was already present
on that host. This was an uncached build on the same machine, and the
independent-machine build was subsequently performed in hosted CI.

The image contains the candidate source inventory with SHA-256
`a5519e4fe3f318d6a67cf3fd5e3f78a3380c41db0ef7f77ca8da7fe1b44ef4f1`.
It predates this report and the final handoff and inventory updates.
The code and test inputs used for the build are unchanged by those updates.

The local image ID is
`sha256:2e0ba391e3480a2ddad71bd5efb91c620bc4135e4327631c6ea6927f5427742f`.
The exported Docker archive is
`dynetkat-a2-linux-amd64.tar` with SHA-256
`1f81bd303e49e71ab8de72baace0a88c710a27e9201d3e6c3a5320e6c91b4cd6`.
The archive, checksum and build and verification logs are stored locally
in `~/.cache/dynetkat-a2-2e0ba391/`. The archive is not committed or
publicly distributed. Redistribution review remains open.

After obtaining the archive and its checksum file, run from their directory

```sh
sha256sum -c dynetkat-a2-linux-amd64.tar.sha256
docker load -i dynetkat-a2-linux-amd64.tar
docker run --rm --network none dynetkat-a2:clean-local
```

The archive was loaded back into Docker and the image ID matched.
The network-disabled release verification passed, including all three
standalone package consumers, Lean integration checks, evidence audits
and 47 Python tests. The image has no host mounts or Git checkout. This
verifies saved evidence and local builds, not a fresh replay of external
native tools. The hosted runner independently rebuilt the integration image without cache
and verified it with networking disabled. See [the successful run](https://github.com/sarmadiali98/NetKATLean/actions/runs/50837762766).
This checks a fresh hosted build, and does not test loading the local archive
on a second machine.

Python support is declared as 3.12 through 3.14. The container used
Python 3.12.10 and pytest 8.3.5. A separate fresh Python 3.14 environment
ran all 47 Python tests with the pinned test dependencies. Intermediate
Python versions are supported by the declared range and were not separately
tested here. The Docker base is digest-pinned, but Debian package repositories
and installer downloads can change. The exported image checksum identifies
the tested bytes, and a later rebuild need not be byte-identical.
