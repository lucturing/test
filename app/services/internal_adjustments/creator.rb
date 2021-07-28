module InternalAdjustments
  class Creator
    attr_reader :source

    def initialize(source:)
      @source = source
    end

    def process
      true
    end
  end
end
