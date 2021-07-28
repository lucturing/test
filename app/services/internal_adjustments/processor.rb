module InternalAdjustments
  class Processor
    attr_reader :ia

    def initialize(ia:)
      @ia = ia
    end

    def process
      true
    end
  end
end
