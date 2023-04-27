module Kyc
  class Sync
    attr_reader :from, :person_application_id

    def initialize(from: 6.hours.ago, person_application_id: nil)
      @from = from
      @person_application_id = person_application_id
    end

    def process
      (person_application_id ? individual_data : all_data).map do |kd|
        Upserter.new(data: kd).process
      end
    end

    # this always returns an array of objects, typically with length 1 though
    def individual_data
      kyc_api.get(person_application_id: person_application_id)&.data&.data
    end

    def all_data
      kyc_api.all(from: from) || []
    end

    def kyc_api
      @kyc_api ||= Vault::Client.new(context: Vault::Client::TP_FBO_KEY).kyc_api
    end
  end
end
