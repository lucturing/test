module Transactions
  class RecurringIdentifier
    attr_accessor :user

    WHITELIST_CATEGORIES = [
      'rent/mortgage',
      'insurance',
      'loan payment',
      'utilities'
    ]

    def initialize(user)
      @user = user
    end

    def run
      clean_name_distribution
    end

    def possible_bills
      possible_bills = []
      frequency_matched_distribution.map do |key, v|
        bill_category_inclusion = []
        v[:transactions]
          .collect { |t| t.category.name }
          .map do |cat|
            bill_category_inclusion <<
              Transactions::RecurringFilter::WHITELIST_CATEGORIES.include?(cat)
          end

        if bill_category_inclusion.select { |val| val == true }.length >= 2
          # atleast 2 times it was a bill
          possible_bills << v[:transactions].sort_by { |t| t.display_date }.last
        end
      end
      possible_bills
    end

    def frequency_matched_distribution
      clean_name_distribution.reject { |k, v| v[:count] < 3 }
    end

    def clean_name_distribution
      if !@distribution
        @distribution = Hash.new(0)
        transactions.each do |transaction|
          key = transaction.extracted_name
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

    def range_start
      (Time.now.utc.beginning_of_month - 3.months).beginning_of_day
    end

    def range_end
      (Time.now.utc.beginning_of_month - 1.day).end_of_day
    end

    def transactions
      @transactions ||=
        account.transactions.real.where(occurred_at: range_start..range_end)
    end
  end
end
