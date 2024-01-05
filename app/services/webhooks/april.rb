module Webhooks
  class April
    UPDATE_EVENTS = %w[
      application.exit
      user.interview.flow.finish
      user.interview.section.finish
      user.data.return_status_changed
      user.data.filing_status_changed
      user.action.data_consent_signed
      user.action.refund_advance_requested
    ]

    attr_reader :record

    def initialize(record:)
      @record = record
    end

    def process
      return false unless event
      if event.in?(UPDATE_EVENTS)
        return false unless tax_filing
        ::April::Updater.new(tax_filing: tax_filing).process
      end
      record.update(processed_at: Time.current)
    end

    def tax_filing
      return nil unless user
      @tax_filing ||= user.tax_filings.find_by(year: metadata.taxYear)
    end

    def user
      @user ||= User.find_by(email: metadata.userId)
    end

    def metadata
      @metadata ||= OpenStruct.new(record.params['eventMetadata'])
    end

    def event
      metadata.eventType
    end
  end
end
