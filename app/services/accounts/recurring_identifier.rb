module Accounts
  class RecurringIdentifier
    attr_reader :account

    WHITELIST_CATEGORIES = [
      'rent/mortgage',
      'insurance',
      'loan payment',
      'utilities',
      'student loans'
    ]

    def initialize(account:)
      @account = account
    end

    def process
      possible_bills.map do |item|
        RecurringStreamUpserter.new(data: item).process
      end
    end

    def possible_bills
      possible_bills = []
      clean_name_distribution.map do |key, v|
        bill_category_inclusion = []
        v[:transactions].map do |t|
          bill_category_inclusion <<
            (
              WHITELIST_CATEGORIES.include?(t.category.name) ||
                WHITELIST_CATEGORIES.include?(t.original_category)
            )
        end
        ct = bill_category_inclusion.select { |val| val == true }.length
        if ct >= 2 && ct <= 4
          # atleast 2 times it was a bill
          sorted = v[:transactions].sort_by { |t| t.display_date }
          first = sorted.first
          last = sorted.last
          possible_bills <<
            OpenStruct.new(
              last_date: last.occurred_at.to_date,
              last_amount_in_cents: last.amount_in_cents.abs,
              merchant_name: last.name,
              status: 'ACTIVE',
              frequency: 'MONTHLY',
              is_active: true,
              first_date: first.occurred_at,
              description: last.description,
              category: last.category.name,
              average_amount_in_cents:
                (sorted.sum(&:amount_in_cents).to_f / sorted.count).round.abs,
              transaction_ids: v[:transactions].map(&:id).compact
            )
        end
      end
      possible_bills
    end

    def clean_name_distribution
      if !@distribution
        @distribution = Hash.new(0)
        transactions.each do |transaction|
          key = transaction.name
          if @distribution.has_key?(key)
            @distribution[key][:count] += 1
            @distribution[key][:transactions] << transaction
          else
            @distribution[key] = { count: 1, transactions: [transaction] }
          end
        end
        @distribution = @distribution.sort_by { |k, v| v[:count] }.reverse.to_h
      end
      @distribution
    end

    def transactions
      @transactions ||=
        account
          .trans
          .real
          .not_hold
          .debit
          .not_archived
          .where(
            display_date:
              3.months.ago.beginning_of_month..Time.current.beginning_of_month,
            transfer_id: nil,
            check_deposit_id: nil,
            bill_payment_id: nil
          )
          .not_microdeposit
          .joins(:category)
          .where.not(category: { name: 'credit card payment' })
    end
  end
end
