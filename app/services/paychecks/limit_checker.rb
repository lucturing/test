module Paychecks
  class LimitChecker
    attr_reader :account, :disbursements, :date

    # finds all disbursements that are to a counterparty,
    # sums the amounts, and then checks amount against the limit
    # for the automation limit type
    def initialize(account:, disbursements:, date:)
      @disbursements =
        disbursements
          .map { |d| OpenStruct.new(d) }
          .select { |d| d.to_type == 'Counterparty' }
      @account = account
      @date = date
    end

    def errors
      disbursements.empty? ? [] : checker.errors
    end

    def amounts
      disbursements.map { |d| d.amount_in_cents }.sum
    end

    def sample_counterparty
      @sample_counterparty ||=
        Counterparty.find_by(id: disbursements.map { |d| d.to_id })
    end

    def checker
      @checker ||=
        Limits::Checker.new(
          from: account,
          to: sample_counterparty,
          limit_type: LimitRestriction::AUTOMATION_ACH_CREDIT_KEY,
          date: date,
          process_now: false,
          amount_in_cents: amounts
        )
    end
  end
end
