# ruby-minigraph

[![Gem Version](https://badge.fury.io/rb/ruby-minigraph.svg)](https://badge.fury.io/rb/ruby-minigraph)
[![test](https://github.com/kojix2/ruby-minigraph/actions/workflows/ci.yml/badge.svg)](https://github.com/kojix2/ruby-minigraph/actions/workflows/ci.yml)
[![Docs Latest](https://img.shields.io/badge/docs-latest-blue.svg)](https://kojix2.github.io/ruby-minigraph/)
[![The MIT License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE.txt)
[![DOI](https://zenodo.org/badge/339645970.svg)](https://zenodo.org/badge/latestdoi/339645970)

:curly_loop: [minigraph](https://github.com/lh3/minigraph) - the sequence-to-graph mapper - for [Ruby](https://github.com/ruby/ruby)

## Installation

The gem includes the minigraph 0.20 sources and builds the native library
during installation. Install a C compiler, Make, Git and zlib development
headers first. On Ubuntu, use `sudo apt install build-essential git zlib1g-dev`.
On macOS, install the Xcode command line tools.

```sh
gem install ruby-minigraph
```

<details>
<summary><b>Compiling from source</b></summary>

```sh
git clone --recursive https://github.com/kojix2/ruby-minigraph
cd ruby-minigraph
bundle install
bundle exec rake minigraph:build
bundle exec rake install
```

</details>

## Quick Start

Map a FASTA or FASTQ file to a reference FASTA or a GFA graph. The example
uses files included in a recursive checkout.

```ruby
require "minigraph"

target = "ext/minigraph/test/MT-human.fa"
query = "ext/minigraph/test/MT-orangA.fa"

Minigraph.map_file(target, query) do |hit|
  puts [hit.query_name, hit.path, hit.path_start, hit.path_end, hit.mapq].join("\t")
end
```

`map_file` streams mappings, supports gzip-compressed files and returns an
Enumerator without a block. Each input record is mapped independently.
Unmapped queries produce no hits.

## Mapping sequences

Pass a sequence string to `Minigraph.map` to get an array of
`Minigraph::Mapping` objects. For many queries against one target, open a
mapper once to reuse its index.

```ruby
require "minigraph"

graph = "ext/minigraph/test/MT.gfa"
reads = "ext/minigraph/test/MT-human.fa"
sequence = File.readlines(reads).drop(1).map(&:chomp).join[0, 1500]

hits = Minigraph.map(graph, sequence, name: "read1", cigar: true)
puts hits.first.cigar

Minigraph::Mapper.open(graph, preset: :lr, threads: 4) do |mapper|
  mapper.map(sequence, name: "read1").each { |hit| puts hit }
  mapper.map_file(reads).each { |hit| puts hit if hit.primary? }
end
```

The block releases native resources even on exceptions. If you use
`Mapper.new`, call `close` when finished. Use a separate mapper per thread.
The mapping methods accept these options when creating the index.

| Keyword | Default | Meaning |
| --- | --- | --- |
| `preset` | `:lr` | Mapping preset (`:lr`, `:asm`, `:se`, or `:sr`) |
| `threads` | `1` | Number of threads for indexing |
| `cigar` | `false` | Compute base-level alignments and include the CIGAR tag |
| `secondary` | `false` | Include secondary mappings |

A mapping exposes the 12 GAF fields as `query_name`, `query_length`,
`query_start`, `query_end`, `strand`, `path`, `path_length`, `path_start`,
`path_end`, `matches`, `block_length`, and `mapq`. Coordinates are zero-based,
with exclusive ends. Optional fields are available via `tags` (for example,
`hit.tags["cm"]`), `primary?`, and `cigar`. Use `hit.to_s` for the original
GAF line without a trailing newline. Mappings remain usable after closing
the mapper.

From a checkout, run `bundle exec ruby examples/main.rb TARGET QUERY` to
print GAF for one or more query files.

## Low-level API

The command entry point (`Minigraph.execute("--version")`) and the
`Minigraph::FFI` bindings remain available.

```ruby
require "minigraph"

MG = Minigraph

n_threads = 4

target = "ext/minigraph/test/MT-human.fa"
queries = ["ext/minigraph/test/MT-orangA.fa"]

opt = MG::FFI::MapOpt.new
ipt = MG::FFI::IdxOpt.new
gpt = MG::FFI::GGOpt.new

MG::FFI.mg_opt_set(0, ipt, opt, gpt)

g = MG::FFI.gfa_read(target)

ptr = FFI::MemoryPointer.new(:pointer, queries.length)
ptrs = queries.map{ FFI::MemoryPointer.from_string(_1) }
ptr.write_array_of_pointer(ptrs)

MG::FFI.mg_map_files(g, 1, ptr, ipt, opt, n_threads)

MG::FFI.gfa_destroy(g)
```

## Development

```sh
git clone --recursive https://github.com/kojix2/ruby-minigraph
cd ruby-minigraph
bundle install
bundle exec rake minigraph:build
bundle exec rake test
```

## Contributing

ruby-minigraph is a library under development and there are many points to be improved. 
If you improve the source code, please feel free to send us your pull request. 
Typo corrections are also welcome. 

Bug reports and pull requests are welcome on GitHub at https://github.com/kojix2/ruby-minigraph.

## License

[MIT License](https://opensource.org/licenses/MIT).
