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
        if override&.applicable?
          return override.amount_in_cents
        else
          risk = obj.is_a?(Card) && obj.is_vip? ? 'vip' : obj.risk_score

          field = "#{risk}_#{period}_#{limit_type}_limit"

          if obj.bank.respond_to?(field.to_sym)
            obj.bank.send(field)
          else
            raise Limits::BankLimitFinder::LimitNotFoundError.new(
                    "Bank ##{obj.bank.id} does not define #{field}"
                  )
          end
        end
      end

      def override
        @override ||=
          case obj
          when Card
            if obj.virtual?
              Limits::Overrides::VirtualCard.new(account: obj.account)
            end
          else
            nil
          end
      end
    end
  end
end
