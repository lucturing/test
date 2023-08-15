module RecurringItemStreams
  class Paychecks < Base
    FLOW = 'paycheck'
    LIMITED_CATEGORIES = ['other income', 'paycheck']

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
          .not_archived
          .credit
          .not_microdeposit
          .where(
            transfer_id: nil,
            check_deposit_id: nil,
            bill_payment_id: nil,
            direct_deposit: true,
            occurred_at: 3.months.ago.beginning_of_month..Time.current
          )
          .where('trans.amount_in_cents <= ?', 10_000_00)
          .where('trans.processed_name not ilike ?', '%Jpmorgan Chase%')
          .where('trans.processed_name not ilike ?', '%Irs Treas%')
          .where('trans.processed_name not ilike ?', '%Tcs Treas%')
          .joins(:category)
          .where(category: { name: LIMITED_CATEGORIES })
          .order(:occurred_at)
    end

    def qualifiers_for(trans)
      {
        'monthly' => PaycheckQualifiers::Monthly.new(trans: trans).qualifies?,
        'semi_monthly' =>
          PaycheckQualifiers::SemiMonthly.new(trans: trans).qualifies?,
        'every_other_week' =>
          PaycheckQualifiers::EveryOtherWeek.new(trans: trans).qualifies?,
        'weekly' => PaycheckQualifiers::Weekly.new(trans: trans).qualifies?
      }
    end

    def decision(trans)
      sorted = trans.sort_by(&:occurred_at)
      matchers = qualifiers_for(sorted)

      return unless matchers.values.include?(true)

      attrs = {
        flow: FLOW,
        last_date: sorted.last.occurred_at.to_date,
        last_amount_in_cents: sorted.last.amount_in_cents.abs,
        merchant_name: sorted.last.processed_name,
        status: 'ACTIVE',
        first_date: sorted.first.occurred_at.to_date,
        description: sorted.last.description,
        category: 'paycheck',
        is_active: true,
        average_amount_in_cents:
          (sorted.sum(&:amount_in_cents).to_f / sorted.count).round.abs,
        transaction_ids: sorted.map(&:id).compact
      }

      @items <<
        OpenStruct.new(
          attrs.merge(
            frequency:
              if matchers['monthly']
                'monthly'
              elsif matchers['semi_monthly']
                'semi_monthly'
              elsif matchers['every_other_week']
                'every_other_week'
              elsif matchers['weekly']
                'weekly'
              end
          )
        )
    end
  end
end
