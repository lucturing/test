module Counterparties
  class Destroyer
    attr_reader :counterparty

    def initialize(counterparty:)
      @counterparty = counterparty
    end

    # @todo:
    # - never delete the object
    # - deactivate any scheduled transfers
    # - deactivate any pending unprocessed transfers
    # - flag as archived
    def process
      true
    end
  end
end
