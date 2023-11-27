module Counterparties
  class UnusedArchiver
    attr_reader :counterparty

    class << self
      def enqueue_culling
        Counterparty
          .plaid
          .active
          .where('created_at < ?', 90.days.ago)
          .where.not(id: ineligible_ids)
          .pluck(:id)
          .map { |id| Counterparties::UnusedArchiverJob.perform_later(id: id) }
      end

      def ineligible_ids
        (
          Transfer
            .where(from_type: 'Counterparty', provider: 'ach')
            .where('process_on >= ?', 90.days.ago)
            .pluck(:from_id) +
            Transfer
              .where(to_type: 'Counterparty', provider: 'ach')
              .where('process_on >= ?', 90.days.ago)
              .pluck(:to_id)
        ).uniq
      end
    end

    def initialize(counterparty:)
      @counterparty = counterparty
    end

    def process
      destroyer.process
      if destroyer.counterparty.plaid_access_token.present?
        ErrorLog.create(
          escalation: ErrorLog::SRE_ESCALATION,
          message: 'Counterparty archival failed',
          source: counterparty,
          location: 'Counterparties::UnusedArchiver#process'
        )
        return false
      else
        counterparty.update(internal_notes: 'Archived from aging out.')
        return true
      end
    end

    def destroyer
      @destroyer ||=
        Counterparties::Destroyer.new(
          counterparty: counterparty,
          user: counterparty.creator
        )
    end
  end
end
