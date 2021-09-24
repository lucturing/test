module Limits
  class BankLimitFinder
    class LimitNotFoundError < StandardError
    end

    class << self
      def amount_for(account:, limit_type:, period:)
        unless account.bank
          raise LimitNotFoundError.new(
                  "Account ##{account.id} does not have a bank to check"
                )
        end

        field = "#{account.risk_score}_#{period}_#{limit_type}_limit"

        if account.bank.respond_to?(field.to_sym)
          account.bank.send(field)
        else
          raise LimitNotFoundError.new(
                  "Bank ##{account.bank.id} does not define #{field}"
                )
        end
      end
    end
  end
end
