module Kpis
  class Base
    FEE_PER_ACCOUNT_IN_CENTS = 500
    FEE_PER_APP_IN_CENTS = 1500
    FEE_PER_CARD_IN_CENTS = 500
    INTERCHANGE_RATE = 0.01
    PORTIONALITY_FOR_INTERCHANGE = 0.3

    def avg(arr, round: false)
      base = ('%.2f' % (arr.sum.to_f / arr.size)).to_f
      round ? base.round : base
    end

    def median(arr, round: false)
      return nil if arr.empty?
      sorted = arr.sort
      len = sorted.length
      base = (sorted[(len - 1) / 2] + sorted[len / 2]) / 2.0
      base = ('%.2f' % base).to_f
      round ? base.round : base
    end
  end
end
