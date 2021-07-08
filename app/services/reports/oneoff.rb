module Reports
  class Oneoff
    include ApplicationHelper

    def card_spend_monthly(from: nil)
      data = {}
      d = from || Time.current.beginning_of_year
      while d < Time.current
        data[d.strftime('%m/%Y')] =
          Tran
            .where(occurred_at: d.beginning_of_month..d.end_of_month)
            .from_card
            .not_hold
            .debit
            .sum(:amount_in_cents)
        d += 1.month
      end
      rows = [%w[date amount]]
      data.map do |date, amount_in_cents|
        rows << [date, cents_to_dollars(amount_in_cents.abs)]
      end
      rows
    end
  end
end
