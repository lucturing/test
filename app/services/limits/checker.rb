module Limits
  class Checker
    attr_reader :account, :limit_type, :date, :amount_in_cents, :errors

    def initialize(
      account:,
      limit_type:,
      date: Date.current.iso8601,
      amount_in_cents:
    )
      @account = account
      @limit_type = limit_type
      @amount_in_cents = amount_in_cents
      @date = date
      @errors = []
      validate
    end

    def validate
      if limit_type.to_sym.in?([:wire])
        send("validate_#{limit_type}")
      else
        @errors << { limit_type: 'Is not able to be checked' }
      end
    end

    def validate_wire
      xfers =
        Transfer.where(
          account: account,
          provider: Transfer::WIRE_KEY,
          process_on: date
        )

      amount = xfers.sum(:amount_in_cents)
      if amount.to_i + amount_in_cents >
           Accounts::TransferVelocityComparator::WIRE_LIMIT_IN_CENTS
        @errors << {
          amount_in_cents:
            "Sorry, this is over your wire limit for #{date.strftime('%m/%d/%Y')}"
        }
      end
    end
  end
end
