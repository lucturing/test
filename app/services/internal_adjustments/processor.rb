module InternalAdjustments
  class AlreadyProcessedError < StandardError
  end
  class ProcessingFailedError < StandardError
  end
  class Processor
    attr_reader :ia

    def initialize(ia:)
      @ia = ia
    end

    def process
      if ia.in_processing? || ia.completed_processing?
        raise AlreadyProcessedError
      end
      true
    end
  end
end
