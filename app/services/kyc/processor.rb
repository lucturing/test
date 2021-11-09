module Kyc
  class Processor
    attr_reader :kyc_datum

    def initialize(kyc_datum)
      @kyc_datum = kyc_datum
    end

    def process
      handle_manual_review if kyc_datum.manual_review?
    end

    private

    def handle_manual_review
      kyc_datum.person_application.update(awaiting_documentation: true)
    end
  end
end
