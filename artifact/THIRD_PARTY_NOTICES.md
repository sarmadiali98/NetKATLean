# Third-party material and redistribution review

This is a source-candidate inventory, not a blanket license grant.
The project itself has no located license grant. The candidate remains
internal until the rights holders approve a project license and resolve
the entries marked pending. See the [release plan](../docs/ARTIFACT_RELEASE_PLAN.md).

| Material | Provenance and treatment |
|---|---|
| DyNetiKAT v1.1 | [Pinned source](https://github.com/hcantunc/DyNetiKAT/tree/1c6bd422377853378c7516a7875009fcfb5ba881) is identified by revision `1c6bd422377853378c7516a7875009fcfb5ba881` in the local lock. The source archive contains an MIT license, preserved in [DyNetiKAT-MIT.txt](licenses/DyNetiKAT-MIT.txt). The three native JSON inputs are copies, and the FatTree inputs are generated from that source. Retain the notice with these files. The native tool itself is not bundled. |
| KATch | [Pinned KATch source](https://github.com/cornell-netlab/KATch/tree/c47e7419c5b78f48361faeeaadfbe56b430eb224) supplies published benchmark inputs and topology translations. Its [Apache 2.0 license](licenses/KATch-Apache-2.0.txt) is preserved. The external JVM tool and JAR are not bundled. Retain applicable upstream notices with any future vendored code. |
| Internet Topology Zoo | Topology-derived inputs include translations of Mren, Belnet2003 and Cogentco through KATch. Credit the [Internet Topology Zoo](https://topology-zoo.org/dataset.html), Simon Knight, Hung X. Nguyen, Nickolas Falkner, Rhys Bowden and Matthew Roughan, [The Internet Topology Zoo](https://doi.org/10.1109/JSAC.2011.111002). The [dataset record](https://researchdata.edu.au/internet-topology-zoo-data-set/4045587) and [upstream license](https://github.com/mroughan/InternetTopologyZoo/blob/main/LICENSE) identify CC BY 4.0. The benchmark extracts adjacency and translates it into policies. See [license text](licenses/TopologyZoo-CC-BY-4.0.txt). |
| StacKAT | Jules Jacobs, Nate Foster, Tobias Kappé, Dexter Kozen, Saada Lily, Alexandra Silva and Jana Wagemaker, [StacKAT artifact](https://doi.org/10.5281/zenodo.15464342), CC BY 4.0 according to the record metadata. The pinned HTML is fetched separately and is not bundled. The adapters invoke its native functions. Keep attribution and identify any future modifications to the artifact. [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). |
| Temporal NetKAT compiler | **Pending.** The [pinned upstream tree](https://github.com/rabeckett/Temporal-NetKAT/tree/829d1847c18d77f40501fe4d988eec6e7867c94d) has no located root license grant. Experimental patches in `benchmarks/temporal-review` and `benchmarks/temporal-adversarial` contain upstream context. Review these and any copied material before redistribution. The source is fetched separately. Public availability alone does not establish a grant. |
| Lean and Lake dependencies | [Lean 4 license](licenses/Lean4-Apache-2.0.txt), [mathlib license](licenses/Mathlib-Apache-2.0.txt). The [dependency inventory](lake-dependencies.json) records the pinned revisions and license files inspected in the local Lake checkout. Cli is MIT and the other listed packages have Apache 2.0 root licenses. Their source trees are fetched by Lake and excluded from this source candidate. Review component notices when bundling binaries or sources. |
| Other runtime and build tools | Python, Node.js, Java, sbt, Scala, OCaml, Maude and the native NetKAT backend are external prerequisites for relevant live runs. The source candidate excludes their binaries. The planned offline image needs a separate package and license inventory, including OS packages and base image layers. |

The frozen evidence archive contains inputs and execution logs. It is
preserved byte for byte. Its contents and all derived data retain the
applicable upstream attribution. Historical logs may contain absolute
paths and host details. Review these before any public deposit.

These observations record license files and public metadata. They do
not establish ownership of every contribution or constitute legal advice.
