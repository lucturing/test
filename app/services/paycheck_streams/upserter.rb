module PaycheckStreams
  class Upserter
    attr_reader :incoming_ach_datum

    def initialize(incoming_ach_datum:)
      @incoming_ach_datum = incoming_ach_datum
    end

    def process; end
  end
end
