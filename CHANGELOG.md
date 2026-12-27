# Changelog

## 0.0.20.2

- Map a sequence with `Minigraph.map` or stream FASTA and FASTQ hits with
  `Minigraph.map_file`, including gzip-compressed queries.
- Reuse a native index across queries with `Minigraph::Mapper.open`.
- Inspect GAF coordinates, tags, mapping quality and optional CIGAR strings
  on `Minigraph::Mapping` objects.
- Keep the existing CLI and FFI entry points and the bundled minigraph 0.20.
  Build the native library from source when installing the gem.
