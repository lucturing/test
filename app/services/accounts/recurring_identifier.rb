module Accounts
  class RecurringIdentifier
    attr_reader :account

    WHITELIST_CATEGORIES = [
      'rent/mortgage',
      'insurance',
      'loan payment',
      'utilities',
      'student loans',
      'education'
    ]

    EXCLUDED_CATEGORIES = [
      'cash',
      'eating out',
      'groceries',
      'personal care',
      'transportation',
      'ride share',
      'shopping',
      'travel'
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
        cat_exclusion = []
        v[:transactions].map do |t|
          bill_category_inclusion <<
            (
              WHITELIST_CATEGORIES.include?(t.category.name) ||
                WHITELIST_CATEGORIES.include?(t.original_category)
            )
          cat_exclusion <<
            (
              (
                EXCLUDED_CATEGORIES.include?(t.category.name) ||
                  EXCLUDED_CATEGORIES.include?(t.original_category)
              )
            )
        end
        exclusion_percent =
          if cat_exclusion.present?
            exc_ct = cat_exclusion.select { |t| t == true }.count
            exc_ct.to_f / cat_exclusion.count
          else
            0
          end

        promote =
          if bill_category_inclusion.detect { |t| t == true }
            # the merchant has transactions in the allow list
            true
          elsif exclusion_percent >= 0.5
            # the merchant has some trans in excluded categories and they
            # constitute atleast half of the set, is bad
            false
          elsif v[:transactions].count === 3
            # the merchant is not explicitly good or bad, so rely on frequency
            # for monthly
            # need to do a time distance check to see if the days are reasonably close
            sorted = v[:transactions].sort_by(&:occurred_at)
            first = sorted.first.occurred_at
            last = sorted.last.occurred_at
            if first.month == last.month
              false
            else
              eligible_days = []
              d = first - 6.days
              while d < first + 6.days
                eligible_days << d.day
                d += 1.day
              end
              eligible_days.include?(last.day)
            end
          else
            false
          end

        if promote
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
          .joins(:category)
          .where.not(category: { name: 'credit card payment' })
    end
  end
end
