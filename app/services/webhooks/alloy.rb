module Webhooks
  class Alloy
    attr_reader :record, :root_data, :data

    def initialize(record:)
      @record = record
      @root_data = OpenStruct.new(record.params)
      @data ||= OpenStruct.new(root_data.data)
    end

    def process
      if root_data.type == 'update:journeyapplications:live' ||
           root_data.type == 'update:journeyapplications:sandbox'
        process_journey
      else
        process_evaluation
      end
      record.update(processed_at: Time.current)
    end

    def process_evaluation
      person_application =
        PersonApplication.find_by(kyc_entity_token: data.entity_token)
      return unless person_application

      unless person_application.account_applications.last.kyc_model ==
               ::Alloy::Utils::ZETA_MODEL
        return
      end
      PersonApplications::Kyc::Evaluations::Updater.new(
        person_application: person_application,
        outcome: data.outcome
      ).process
    end

    def process_journey
      return unless data.type == 'completed_application'
      PersonApplication
        .where(kyc_journey_token: data.journey_application_token)
        .map do |pa|
          PersonApplications::Kyc::Journeys::Updater.new(person_application: pa)
            .process
        end
    end
  end
end
