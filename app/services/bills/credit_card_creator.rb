module Bills
  class CreditCardCreator
    DEFAULT_EMOJI = '💳'
    attr_reader :external_account,
                :user,
                :bill,
                :errors,
                :amount_basis,
                :account,
                :amount_in_cents,
                :original_bill_id,
                :split_data,
                :reserve_mode,
                :name,
                :emoji

    delegate :next_payment_due_date, to: :external_account

    def initialize(
      external_account:,
      user:,
      amount_basis:,
      account:,
      amount_in_cents: nil,
      split_data: nil,
      original_bill_id: nil,
      reserve_mode: nil,
      name: nil,
      emoji: DEFAULT_EMOJI
    )
      @amount_basis = amount_basis
      @user = user
      @account = account
      @external_account = external_account
      @amount_in_cents = amount_in_cents
      @split_data = split_data
      @original_bill_id = original_bill_id
      @reserve_mode = reserve_mode || ::Bill.reserve_modes[:smart]
      @name = name
      @emoji = emoji || DEFAULT_EMOJI
      @errors = []
      build
      self
    end

    def build
      @bill =
        Bill.new(
          day_one: next_payment_due_date&.day,
          month_one: next_payment_due_date&.month,
          starts_on: next_payment_due_date,
          frequency: 'monthly',
          creator: user,
          account: account,
          emoji: emoji,
          name: name.to_s.present? ? name : external_account.name,
          source: external_account,
          amount_basis: amount_basis,
          original_bill_id: original_bill_id,
          reserve_mode: reserve_mode,
          split_data: split_data.present? ? JSON.parse(split_data) : []
        )
      if amount_basis == 'other'
        @bill.amount_in_cents = amount_in_cents
      else
        @bill.amount_in_cents = @bill.next_credit_card_payment_amount_in_cents
      end
      @bill
    end

    def create
      validate_amount
      validate_ownerships
      return bill unless errors.empty?

      bill.save if bill.valid?

      if !bill.persisted?
        bill
          .errors
          .messages
          .map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
      end
      bill
    end

    def validate_ownerships
      if !user.accounts.pluck(:id).include?(account.id)
        @errors << {
          field: 'account_id',
          error: 'Must be accessible by the user'
        }
      end

      if !user.external_accounts.pluck(:id).include?(external_account.id)
        @errors << {
          field: 'external_account_id',
          error: 'Must be accessible by the user'
        }
      end
    end

    def validate_amount
      if bill.amount_in_cents.nil?
        @errors << { field: 'amount_in_cents', error: 'Amount must be present' }
      elsif bill.amount_in_cents < 0
        @errors << {
          field: 'amount_in_cents',
          error: 'Must be a positive integer'
        }
      end
    end
  end
end
