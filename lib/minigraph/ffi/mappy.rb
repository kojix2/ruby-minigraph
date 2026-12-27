# frozen_string_literal: true

module Minigraph
  module FFI
    attach_function \
      :mg_verbose_level,
      [:int],
      :int

    attach_function :cmg_open, [:string, IdxOpt.by_ref, MapOpt.by_ref, :int], :pointer
    attach_function :cmg_close, [:pointer], :void
    attach_function :cmg_map, %i[pointer string int32 string], :string
    attach_function :cmg_reader_open, [:string], :pointer
    attach_function :cmg_reader_close, [:pointer], :void
    attach_function :cmg_map_next, %i[pointer pointer pointer], :string
  end
end
