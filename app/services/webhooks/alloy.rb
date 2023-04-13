module Webhooks
  class Alloy
    attr_reader :record, :data

    def initialize(record:)
      @record = record
      d = OpenStruct.new(record.params)
      @data ||= OpenStruct.new(d.data)
    end

    def person_application
      @person_application ||=
        PersonApplication.find_by(kyc_entity_token: data.entity_token)
    end

    def process
      unless person_application &&
               person_application.account_applications.last.kyc_model ==
                 ::Alloy::Utils::ZETA_MODEL
        return
      end
      PersonApplications::KycUpdater.new(
        person_application: person_application,
        outcome: data.outcome
      ).process
      record.update(processed_at: Time.current)
    end
  end
end
