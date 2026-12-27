# frozen_string_literal: true

module Minigraph
  # One GAF alignment. All coordinates are zero-based, end-exclusive.
  class Mapping
    attr_reader :query_name, :query_length, :query_start, :query_end, :strand,
                :path, :path_length, :path_start, :path_end, :matches, :block_length,
                :mapq, :tags

    def initialize(line)
      @line = line.chomp.freeze
      fields = @line.split("\t")
      raise Error, "incomplete GAF record" if fields.length < 12

      @query_name = fields[0]
      @query_length, @query_start, @query_end = fields[1, 3].map { |v| Integer(v, 10) }
      @strand, @path = fields[4, 2]
      @path_length, @path_start, @path_end, @matches, @block_length, @mapq =
        fields[6, 6].map { |v| Integer(v, 10) }
      @tags = fields.drop(12).each_with_object({}) do |field, tags|
        key, type, value = field.split(":", 3)
        tags[key] = case type
                    when "i" then Integer(value, 10)
                    when "f" then Float(value)
                    else value
                    end
      end
    end

    def primary?
      tags["tp"] == "P"
    end

    def cigar
      tags["cg"]
    end

    # Original GAF record without the trailing newline.
    def to_s
      @line
    end
  end
end
