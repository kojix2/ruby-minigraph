# frozen_string_literal: true

module Minigraph
  # A reusable index of a FASTA reference or GFA graph.
  class Mapper
    # Yield a mapper and release the index even if the block raises.
    # Without a block, the caller should call #close.
    def self.open(target, **options)
      mapper = new(target, **options)
      return mapper unless block_given?

      begin
        yield mapper
      ensure
        mapper.close
      end
    end

    # @param preset [Symbol, String] lr, asm, se or sr (single query at a time)
    # @param threads [Integer] threads used for indexing
    # @param cigar [Boolean] compute base-level alignments
    # @param secondary [Boolean] include secondary mappings
    def initialize(target, preset: :lr, threads: 1, cigar: false, secondary: false)
      unless threads.is_a?(Integer) && threads.between?(1, 2**31 - 1)
        raise ArgumentError, "threads must be a positive 32-bit integer"
      end
      raise ArgumentError, "unknown mapping preset: #{preset}" unless %w[lr asm se sr].include?(preset.to_s)

      io = FFI::IdxOpt.new
      mo = FFI::MapOpt.new
      go = FFI::GGOpt.new
      FFI.mg_opt_set(nil, io, mo, go)
      FFI.mg_opt_set(preset, io, mo, go)
      mo[:flag] |= FFI::M_CIGAR if cigar
      mo[:flag] |= FFI::M_PRINT_2ND if secondary

      path = File.expand_path(target)
      pointer = FFI.cmg_open(path, io, mo, threads)
      raise Error, "cannot read or index target: #{path}" if pointer.null?

      @handle = ::FFI::AutoPointer.new(pointer, FFI.method(:cmg_close))
    end

    # @return [Array<Mapping>] hits for one sequence, empty when unmapped
    def map(sequence, name: "query")
      check_open
      unless name.is_a?(String) && !name.empty? && !name.match?(/[\s\0]/)
        raise ArgumentError, "query name must be a non-empty string without whitespace or NUL"
      end
      unless sequence.is_a?(String) && sequence.bytesize < 2**31 && !sequence.match?(/[\s\0]/)
        raise ArgumentError, "expected a raw sequence without whitespace or NUL"
      end

      gaf = FFI.cmg_map(@handle, sequence.tr("Uu", "Tt"), sequence.bytesize, name)
      gaf.each_line.map { |line| Mapping.new(line) }
    end

    # Stream hits from a FASTA or FASTQ file, optionally gzip-compressed.
    # @yieldparam hit [Mapping]
    # @return [Enumerator] if no block is given
    def map_file(query)
      return enum_for(__method__, query) unless block_given?

      check_open
      path = File.expand_path(query)
      status = ::FFI::MemoryPointer.new(:int)
      pointer = FFI.cmg_reader_open(path)
      raise Error, "cannot open query: #{path}" if pointer.null?

      reader = ::FFI::AutoPointer.new(pointer, FFI.method(:cmg_reader_close))

      begin
        loop do
          check_open
          gaf = FFI.cmg_map_next(@handle, reader, status)
          break if status.read_int == -1
          raise Error, "invalid FASTA/FASTQ record: #{path}" unless gaf

          gaf.each_line { |line| yield Mapping.new(line) }
        end
      ensure
        reader.free
      end
    end

    def closed?
      @handle.nil?
    end

    def close
      handle = @handle
      @handle = nil
      handle&.free
      nil
    end

    private

    def initialize_copy(_other)
      raise TypeError, "cannot copy a native mapper"
    end

    def check_open
      raise Error, "mapper is closed" if closed?
    end
  end
end
