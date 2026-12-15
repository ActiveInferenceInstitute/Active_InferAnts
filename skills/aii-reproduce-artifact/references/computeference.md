# Active Computeference manuscript integrity

The manuscript audit pins a specific PDF digest across the repository, GitHub release and Zenodo. Download the requested 1.0.2 edition, verify the documented SHA-256 and PDF page count, and compare the applicable distribution channels. The software bytes use their own edition and deposit. [Published verification record](https://github.com/ActiveInferenceInstitute/active-computeference/blob/9d9b017c8b035f0936f1922228960639e1ae249a/docs/release-verification-1.0.2.md)

## Resolve a matching page count and mismatched digest

Compare the distribution's original PDF bytes to the witness before making any local transformations. Two files with equal page count can differ in content or rendering metadata. If the digest differs, retain the independently measured hash and the channel from which each file came. Use the matching edition's manifest when checking another copy. A locally rebuilt file opens a separate reproducibility check with its own source, renderer and output hashes.
