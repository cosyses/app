# frozen_string_literal: true

module Main
  module Relations
    class Notes < Main::DB::Relation
      schema :notes, infer: true
    end
  end
end
