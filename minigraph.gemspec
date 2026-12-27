# frozen_string_literal: true

require_relative "lib/minigraph/version"

Gem::Specification.new do |spec|
  spec.name          = "ruby-minigraph"
  spec.version       = Minigraph::VERSION
  spec.authors       = ["kojix2"]
  spec.email         = ["2xijok@gmail.com"]

  spec.summary       = "Ruby bindings for minigraph"
  spec.description   = "Map sequences and FASTA/FASTQ files to reference sequences or GFA graphs with minigraph."
  spec.homepage      = "https://github.com/kojix2/ruby-minigraph"
  spec.license       = "MIT"
  spec.required_ruby_version = ">= 2.5"

  # Ship the native sources and license, even when packaging after a local build.
  spec.files = %w[README.md LICENSE.txt CHANGELOG.md ext/Rakefile ext/minigraph.patch
                  ext/minigraph/Makefile ext/minigraph/LICENSE.txt] +
               Dir["lib/**/*.rb", "ext/cmappy/*.{c,h}", "ext/minigraph/*.{c,h}", "examples/*.rb"]
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"
  spec.metadata["source_code_uri"] = "#{spec.homepage}/tree/v#{spec.version}"
  spec.require_paths = ["lib"]

  spec.extensions    = %w[ext/Rakefile]

  spec.add_dependency "ffi", "~> 1.15"
  spec.add_dependency "ffi-bitfield", "~> 0.1"
  spec.add_dependency "rake", "~> 13.0"
end
