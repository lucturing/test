module Kyc
  class Sync
    attr_reader :from, :person_application_id

    def initialize(from: 6.hours.ago, person_application_id: nil)
      @from = from
      @person_application_id = person_application_id
    end

    def process
      (person_application_id ? [individual_data].compact : all_data)
        .map { |kd| Upserter.new(data: kd).process }
    end

    def individual_data
      kyc_api.get(person_application_id: person_application_id)
    end

    def all_data
      kyc_api.all(from: from)
    end

    def kyc_api
      @kyc_api ||= Vault::Client.new(context: Vault::Client::TP_FBO_KEY).kyc_api
    end
  end
end
