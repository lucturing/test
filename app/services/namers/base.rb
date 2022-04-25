module Namers
  class Base
    attr_reader :source, :tx

    def initialize(source:, tx: nil)
      @source = source
      @tx = tx
    end
  end
end
