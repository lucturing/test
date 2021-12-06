module HiddenTemple
  class Check < Base
    attr_reader :transfer
    def initialize(transfer:)
      @transfer = transfer
    end
  end
end
