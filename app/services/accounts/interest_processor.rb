module Accounts
  class InterestProcessor
    attr_reader :snapshot, :payer

    delegate :account,
             :month,
             :year,
             :interest_amount_in_cents,
             :interest_subcode,
             to: :snapshot

    def initialize(snapshot:)
      @snapshot = snapshot
    end

    def process
      @allow_processing = true
      if account.tp_locked
        cancel(reason: 'Account is locked at the bank')
      elsif account.closed?
        cancel(reason: 'Account is closed')
      elsif account.submitted_for_closure?
        cancel(reason: 'Account is pending closure')
      elsif !account.interest_eligible
        cancel(reason: 'Account is not eligible for interest')
      elsif interest_amount_in_cents == 0
        cancel(reason: 'Account has earned $0 interest')
      end

      return false unless @allow_processing

      @payer =
        Accounts::InterestPayout.new(
          account: account,
          amount_in_cents: interest_amount_in_cents,
          month: month,
          year: year,
          subcode: interest_subcode
        )
      completed_processing = payer.process

      if payer.errors.present?
        cancel(reason: 'Interest Payer encountered errors.')
      else
        snapshot.update(
          interest_processed_at: Time.current,
          internal_adjustment: payer.ia,
          interest_payment_status:
            MonthlyAccountSnapshot::COMPLETED_INTEREST_STATUS
        )
      end
    end

    def cancel(reason:)
      @allow_processing = false
      snapshot.update(
        interest_processed_at: Time.current,
        interest_payment_status:
          MonthlyAccountSnapshot::ERRORED_INTEREST_STATUS,
        interest_payment_errors: reason
      )
    end
  end
end
