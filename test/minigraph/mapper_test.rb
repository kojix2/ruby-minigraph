# frozen_string_literal: true

require_relative "../test_helper"
require "open3"
require "tempfile"
require "zlib"

class MapperTest < Minitest::Test
  ROOT = File.expand_path("../../ext/minigraph", __dir__)
  REFERENCE = File.join(ROOT, "test/MT-human.fa")
  GRAPH = File.join(ROOT, "test/MT.gfa")
  QUERY = File.join(ROOT, "test/MT-orangA.fa")

  def sequence
    File.readlines(REFERENCE).drop(1).map(&:chomp).join[0, 1500]
  end

  def test_map_file_matches_native_gaf
    executable = File.join(ROOT, "minigraph#{RbConfig::CONFIG['EXEEXT']}")
    gaf, err, status = Open3.capture3(executable, REFERENCE, QUERY)
    assert status.success?, err
    hits = Minigraph.map_file(REFERENCE, QUERY, threads: 2)
    assert_kind_of Enumerator, hits
    assert_equal gaf.lines.map(&:chomp), hits.map(&:to_s)
    hit = hits.first
    assert_instance_of Minigraph::Mapping, hit
    assert_equal "PA#NC_002083.1X", hit.query_name
    assert_equal "HS#NC_012920.1", hit.path
    assert hit.primary?
    assert_kind_of Integer, hit.tags["cm"]
    assert_kind_of Float, hit.tags["dv"]
    assert_nil hit.cigar
  end

  def test_map_sequence_to_graph
    hit = Minigraph.map(GRAPH, sequence, name: "read1", cigar: true).first
    assert_equal "read1", hit.query_name
    assert_equal sequence.size, hit.query_length
    assert_operator hit.query_end, :>, hit.query_start
    assert_equal "MT_human", hit.path
    assert_equal "+", hit.strand
    assert_operator hit.path_length, :>=, hit.path_end
    assert_operator hit.path_end, :>, hit.path_start
    assert_equal hit.block_length, hit.matches
    assert_operator hit.mapq, :>, 0
    assert_match(/\d+=/, hit.cigar)
  end

  def test_reuse_and_release
    mapper = Minigraph::Mapper.new(REFERENCE, preset: "asm")
    refute mapper.closed?
    hit = mapper.map(sequence).first
    refute_nil hit
    assert_empty mapper.map("NNNN")
    assert_empty mapper.map("")
    assert_equal hit.to_s, mapper.map(sequence).first.to_s
    mapper.close
    mapper.close
    assert mapper.closed?
    assert_raises(Minigraph::Error) { mapper.map(sequence) }
    assert_raises(Minigraph::Error) { mapper.map_file(QUERY).to_a }
    assert_equal "query", hit.query_name
  ensure
    mapper&.close
  end

  def test_gzipped_fastq_and_early_exit
    Tempfile.create(["reads with spaces", ".fq.gz"]) do |file|
      file.close
      Zlib::GzipWriter.open(file.path) do |gz|
        %w[first second].each do |name|
          gz.puts "@#{name} comment", sequence, "+", "I" * sequence.length
        end
      end
      Minigraph::Mapper.open(REFERENCE) do |mapper|
        assert_equal "first", mapper.map_file(file.path).first.query_name
        names = []
        mapper.map_file(file.path) { |hit| names << hit.query_name }
        assert_equal %w[first second], names
      end
    end
  end

  def test_block_closes_mapper_on_error
    mapper = nil
    assert_raises(Minigraph::Error) do
      Minigraph::Mapper.open(REFERENCE) do |m|
        mapper = m
        m.map_file("#{QUERY}.missing").to_a
      end
    end
    assert mapper.closed?
  end

  def test_invalid_inputs
    assert_raises(ArgumentError) { Minigraph::Mapper.new(REFERENCE, threads: 0) }
    assert_raises(ArgumentError) { Minigraph::Mapper.new(REFERENCE, preset: :unknown) }
    assert_raises(Minigraph::Error) { Minigraph::Mapper.new("#{REFERENCE}.missing") }
    Minigraph::Mapper.open(REFERENCE) do |mapper|
      assert_raises(ArgumentError) { mapper.map("ACT\0G") }
      assert_raises(ArgumentError) { mapper.map("ACTG", name: "bad\tname") }
      assert_raises(TypeError) { mapper.dup }
    end
  end

  def test_empty_target_and_truncated_fastq
    Tempfile.create do |file|
      file.puts ">empty"
      file.close
      assert_raises(Minigraph::Error) { Minigraph::Mapper.new(file.path) }
      File.write(file.path, ">short\nACTG\n")
      assert_empty Minigraph.map(file.path, sequence)
      File.write(file.path, "@broken\nACTG\n+\nII\n")
      assert_raises(Minigraph::Error) { Minigraph.map_file(REFERENCE, file.path).to_a }
    end
  end
end
