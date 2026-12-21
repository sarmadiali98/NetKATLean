# Artifact release plan

The current `0.1.0-dev.2183e77` candidate is an internal source snapshot.
[Metadata](../artifact/metadata.json) records the Git base and the
[SHA-256 inventory](../artifact/inventory.sha256) identifies the actual
working-tree contents, including eligible untracked files. The version is
provisional and does not identify a published release.

## Before redistribution

- [ ] Confirm rights holders and choose an explicit project license.
  Add the approved license and copyright notices. The current tree has
  no project license grant.
- [ ] Resolve rights for Temporal compiler patch context and any other
  copied upstream material. Obtain permission or replace the affected
  material with a permitted approach. Preserve the original local evidence.
  If public evidence is reduced, document the resulting reproducibility
  limits and revise the claims accordingly.
- [ ] Review the [third-party notices](../artifact/THIRD_PARTY_NOTICES.md),
  dataset attribution, license texts and notices for the exact distribution.
  External native tools are separate downloads in the source-only plan.
- [ ] Review paths, host metadata and other identifying details in raw
  logs. Preserve frozen evidence. If redaction is needed, create a separate
  derivative with new hashes and document which original evidence remains
  private.
- [ ] Resolve any redistribution obligations for the offline image and
  its base layers. Record package versions, image digest, licenses and
  notices after the clean build in A2.

## Candidate contents

The [inventory policy](../scripts/artifact-inventory.py) selects project
source, package manifests, standalone examples, scripts, documentation,
CI and benchmark evidence. It includes eligible tracked and untracked files.
It excludes `tmp/`, `output/`, Git metadata, local agent instructions,
Python environments, caches and Lake build trees. External checkouts and
tool binaries are excluded. The inventory itself is excluded from its own
hash list. A separate checksum of the final archive will cover it.

The inventory is a snapshot of the working tree. Any edit requires a
refresh. New untracked source files must be included before freezing.
Check with

```sh
python3 -B scripts/artifact-inventory.py --check
```

Refresh after reviewing changes with

```sh
python3 -B scripts/artifact-inventory.py --write
```

The check compares both file membership and hashes in a Git checkout.
In an extracted archive it verifies the listed files without Git.
It cannot establish license clearance or detect extra files in an
extracted directory.

## Archival procedure

The [A2 report](A2_CLEAN_BUILD.md) records the local image and verification.
The image remains local pending redistribution review and independent testing.

1. Resolve the release blockers above. Complete the clean-build, offline
   image and independent-review work in the active roadmap.
2. Select a version and immutable source revision. Review the candidate
   file list, including previously untracked source. Refresh the inventory.
3. Stage only listed files plus `artifact/inventory.sha256` in a new
   directory. Create a versioned source archive with deterministic file
   order, timestamps and ownership. Keep the frozen 384-case files intact.
4. Extract into a clean directory. Verify the inventory and run the
   documented proof, consumer and evidence checks. Test the offline image
   with networking disabled and record host requirements and resources.
5. Produce SHA-256 checksums for the archive and image, plus a software
   inventory and license notices for each. Record the archive version,
   source revision and verification results together.
6. After explicit release authorization, deposit the reviewed assets in
   an archival repository, record the version DOI and link the immutable
   release from the documentation. No deposit has been made.
