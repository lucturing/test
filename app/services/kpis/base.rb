module Kpis
  class Base
    FEE_PER_ACCOUNT_IN_CENTS = 500
    FEE_PER_APP_IN_CENTS = 1500
    FEE_PER_CARD_IN_CENTS = 500
    INTERCHANGE_RATE = 0.01
    PORTIONALITY_FOR_INTERCHANGE = 0.3

    def avg(arr)
      ('%.2f' % (arr.sum.to_f / arr.size)).to_f
    end

    def median(arr)
      return nil if arr.empty?
      sorted = arr.sort
      len = sorted.length
      base = (sorted[(len - 1) / 2] + sorted[len / 2]) / 2.0
      ('%.2f' % base).to_f
    end
  end
end
