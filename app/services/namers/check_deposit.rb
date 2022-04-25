module Namers
  class CheckDeposit < Base
    delegate :to, :status, to: :source

    def name
      if status == 'returned'
        "returned check to #{to.nickname}"
      else
        "added check to #{to.nickname}"
      end
    end

    def predictive_name
      'Mobile check deposit'
    end
  end
end
