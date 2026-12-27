# frozen_string_literal: true

require "minigraph"

target, *queries = ARGV
abort "Usage: ruby examples/main.rb TARGET.fa|TARGET.gfa QUERY.fa [QUERY2.fq.gz ...]" if queries.empty?

Minigraph::Mapper.open(target, threads: 4) do |mapper|
  queries.each do |query|
    mapper.map_file(query) { |hit| puts hit }
  end
end
