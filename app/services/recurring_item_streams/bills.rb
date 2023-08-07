module RecurringItemStreams
  class Bills < Base
    FLOW = 'bill'

    def items
      return @items if @items.present?
      clean_name_distribution.map { |key, v| decision(v[:transactions]) }
      @items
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
            occurred_at:
              3.months.ago.beginning_of_month..Time.current.beginning_of_month,
            transfer_id: nil,
            check_deposit_id: nil,
            bill_payment_id: nil
          )
          .joins(:category)
          .where.not(category: { name: 'credit card payment' })
    end

    def qualifiers_for(trans)
      @qualifiers_for ||=
        { 'monthly' => BillQualifiers::Monthly.new(trans: trans).qualifies? }
    end

    def decision(trans)
      sorted = trans.sort_by { |t| t.display_date }
      matchers = qualifiers_for(sorted)
      return unless matchers.values.include?(true)

      @items <<
        OpenStruct.new(
          flow: FLOW,
          last_date: sorted.last.occurred_at.to_date,
          last_amount_in_cents: sorted.last.amount_in_cents.abs,
          merchant_name: sorted.last.processed_name,
          status: 'ACTIVE',
          frequency: 'MONTHLY', # to update with other freqs when available
          is_active: true,
          first_date: sorted.first.occurred_at.to_date,
          description: sorted.last.description,
          category: sorted.last.category.name,
          average_amount_in_cents:
            (sorted.sum(&:amount_in_cents).to_f / sorted.count).round.abs,
          transaction_ids: sorted.map(&:id).compact
        )
    end
  end
end
