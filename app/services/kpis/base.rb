module Kpis
  class Base
    include MathHelper
    FEE_PER_ACCOUNT_IN_CENTS = 500
    FEE_PER_APP_IN_CENTS = 1500
    FEE_PER_CARD_IN_CENTS = 500
    INTERCHANGE_RATE = 0.01
  end
end
