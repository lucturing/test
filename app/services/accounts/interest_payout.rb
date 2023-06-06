module Accounts
  class InterestPayoutError < StandardError
  end
  class InterestPayout
    attr_reader :account, :amount_in_cents, :errors, :month, :year, :subcode

    def initialize(
      account:,
      amount_in_cents:,
      month: 1.month.ago.month,
      year: 1.month.ago.year,
      subcode: nil
    )
      @account = account
      @creator = Admin.system_account
      @amount_in_cents = amount_in_cents
      @month = month
      @year = year
      @subcode = subcode
      @errors = []
    end

    def payable_account
      InternalAccount.fees_account
    end

    def process
      validate
      if errors.present?
        message = 'Interest could not be paid out'
        ErrorLog.create(
          location: "#{self.class}#process",
          source: account,
          message: message,
          escalation: ErrorLog::SRE_ESCALATION,
          data: {
            errors: errors,
            account_id: account.id,
            month: month,
            year: year
          }
        )
        raise InterestPayoutError.new(message)
      end

      unless ia.save && ia.persisted?
        ia
          .errors
          .messages
          .map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
      end

      ia.process
      ia.reload.completed_processing?
    end

    def ia
      @ia ||=
        InternalAdjustment.new(
          source: account,
          from: payable_account,
          to: account,
          amount_in_cents: amount_in_cents,
          realized_amount_in_cents: amount_in_cents,
          creator: Admin.system_account,
          code: InternalAdjustment::INTEREST_DISBURSEMENT_CODE,
          subcode: subcode,
          idempotency_key:
            "#{InternalAdjustment::INTEREST_DISBURSEMENT_CODE}-#{account.class}-#{account.id}-#{month}-#{year}"
        )
    end

    def validate
      unless payable_account
        @errors << {
          field: 'from',
          error: 'Zeta operational account is not configured'
        }
      end
      unless account.eligible_for_adjustment?
        @errors << {
          field: 'account',
          error: 'Is not able to receive interest payments'
        }
      end

      unless amount_in_cents > 0
        @errors << { field: 'amount_in_cents', error: 'Amount is invalid' }
      end
    end
  end
end
