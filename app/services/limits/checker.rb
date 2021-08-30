module Limits
  class Checker
    attr_reader :source, :to, :limit_type, :date, :amount_in_cents, :errors

    def initialize(
      source:,
      to: nil,
      limit_type:,
      date: Date.current.iso8601,
      amount_in_cents:
    )
      @source = source
      @to = to
      @limit_type = limit_type
      @amount_in_cents = amount_in_cents
      @date = date
      @errors = []
      validate
    end

    def validate
      if limit_type.to_sym.in?(%i[wire ach_credit ach_debit check])
        send("validate_#{limit_type}")
      else
        @errors << { limit_type: 'Is not able to be checked' }
      end
    end

    def nice_date
      @nice_date ||= date.strftime('%m/%d/%Y')
    end

    def validate_wire
      xfers =
        Transfer.where(
          account: source,
          provider: Transfer::WIRE_KEY,
          process_on: date
        )

      amount = xfers.sum(:amount_in_cents).to_i
      if amount + amount_in_cents >
           Accounts::TransferVelocityComparator::WIRE_LIMIT_IN_CENTS
        @errors << {
          amount_in_cents:
            "Sorry, this is over your wire limit for #{nice_date}"
        }
      end
    end

    def validate_check
      checks = CheckDeposit.where(account: source, created_at: date)

      amount = checks.sum(:amount_in_cents).to_i
      if amount + amount_in_cents > CheckDeposit::DEPOSIT_LIMIT_IN_CENTS
        @errors << {
          amount_in_cents:
            "Sorry, this is over your check deposit limit for #{nice_date}"
        }
      end
    end

    def validate_ach_credit
      if amount_in_cents >
           Accounts::TransferVelocityComparator::DEBIT_LIMIT_IN_CENTS
        @errors << {
          amount_in_cents:
            "Sorry, this is over your outgoing transfer limit for #{nice_date}"
        }
      end
    end

    def validate_ach_debit
      account = source.is_a?(Account) ? source : nil

      unless !account
        @errors << { source: "Sorry, this source can't make transfers." }
      end

      xfers = Transfer.where(provider: 'ach', account: source, process_on: date)
      amount = xfers.sum(:amount_in_cents).to_i
      if amount + amount_in_cents >
           Accounts::TransferVelocityComparator::DEBIT_LIMIT_IN_CENTS
        @errors << {
          amount_in_cents:
            "Sorry, this is over your incoming transfer limit for #{nice_date}"
        }
      end
    end
  end
end
