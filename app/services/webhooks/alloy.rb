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
        PersonApplication.find_by(evaluation_id: data.entity_token)
    end

    def process
      return unless person_application
      PersonApplications::KycUpdater.new(
        person_application: person_application,
        outcome: data.outcome
      ).process
      record.update(processed_at: Time.current)
    end
  end
end
