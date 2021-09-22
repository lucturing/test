module BatchTrackers
  class Processor
    attr_reader :batch

    def initialize(batch:)
      @batch = batch
    end

    def process; end
  end
end
