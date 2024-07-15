module Limits
  module Finders
    class Static
      attr_reader :limit_type, :period, :obj

      def initialize(obj:, limit_type:, period:)
        @obj = obj
        @limit_type = limit_type
        @period = period
      end

      def amount_in_cents
        risk = obj.is_a?(Card) && obj.is_vip? ? 'vip' : obj.risk_score

        field = "#{risk}_#{period}_#{limit_type}_limit"
        bank_amount =
          if obj.bank.respond_to?(field.to_sym)
            obj.bank.send(field)
          else
            raise Limits::BankLimitFinder::LimitNotFoundError.new(
                    "Bank ##{obj.bank.id} does not define #{field}"
                  )
          end
        if override&.applicable?
          return(
            if override.amount_in_cents > bank_amount
              bank_amount
            else
              override.amount_in_cents
            end
          )
        else
          bank_amount
        end
      end

      def override
        @override ||=
          case obj
          when Card
            if obj.virtual?
              Limits::Overrides::VirtualCard.new(account: obj.account)
            elsif obj.companion?
              Limits::Overrides::CompanionCard.new(
                card: obj,
                limit_type: limit_type
              )
            else
              nil
            end
          else
            nil
          end
      end
    end
  end
end
