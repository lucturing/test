module Predictive
  class TransDeriver
    attr_reader :item

    def initialize(item:)
      @item = item
    end

    def process
      true
    end
  end
end
