module Bills
  class CreditCardCreator
    attr_reader :external_account,
                :user,
                :bill,
                :errors,
                :amount_basis,
                :account,
                :amount_in_cents,
                :split_data

    delegate :next_payment_due_date, to: :external_account

    def initialize(
      external_account:,
      user:,
      amount_basis:,
      account:,
      amount_in_cents: nil,
      split_data: nil
    )
      @amount_basis = amount_basis
      @user = user
      @account = account
      @external_account = external_account
      @amount_in_cents = amount_in_cents
      @split_data = split_data
      @errors = []
      build
      self
    end

    def payment_amount
      if amount_basis == 'current'
        external_account.balance_in_cents
      elsif amount_basis == 'minimum'
        external_account.minimum_payment_amount_in_cents
      elsif amount_basis == 'statement'
        external_account.last_statement_balance_in_cents
      elsif amount_basis == 'other'
        amount_in_cents
      end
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
          name: external_account.name,
          amount_in_cents: payment_amount,
          source: external_account,
          amount_basis: amount_basis,
          bill_counterparty:
            BillCounterparty.new(
              account: account, name: external_account.name, creator: user
            ),
          split_data: split_data.present? ? JSON.parse(split_data) : []
        )
    end

    def create
      validate_amount
      validate_ownerships
      return bill unless errors.empty?

      bill.save && bill.bill_counterparty.save if bill.valid?

      if !bill.persisted?
        bill.errors.messages.map do |attr, value|
          @errors << { field: attr.to_s, error: value.join(', ') }
        end
      end
      bill
    end

    def validate_ownerships
      if !user.accounts.pluck(:id).include?(account.id)
        @errors <<
          { field: 'account_id', error: 'Must be accessible by the user' }
      end

      if !user.all_external_accounts.pluck(:id).include?(external_account.id)
        @errors <<
          {
            field: 'external_account_id',
            error: 'Must be accessible by the user'
          }
      end
    end

    def validate_amount
      if bill.amount_in_cents.nil?
        @errors << { field: 'amount_in_cents', error: 'Must be present' }
      elsif bill.amount_in_cents.zero?
        @errors << { field: 'amount_in_cents', error: 'Must not be zero' }
      elsif bill.amount_in_cents < 0
        @errors <<
          { field: 'amount_in_cents', error: 'Must be a positive integer' }
      end
    end
  end
end
