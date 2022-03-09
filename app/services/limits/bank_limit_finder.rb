module Limits
  class BankLimitFinder
    INITIAL_VIRTUAL_CARD_LIMIT = 0
    class LimitNotFoundError < StandardError
    end

    class << self
      def amount_for(obj:, limit_type:, period:)
        new(obj: obj, limit_type: limit_type, period: period).amount_in_cents
      end
    end

    attr_reader :limit_type, :period, :obj

    def initialize(obj:, limit_type:, period:)
      @obj = obj
      @limit_type = limit_type
      @period = period
    end

    def amount_in_cents
      unless obj.is_a?(Account) || obj.is_a?(Card)
        ErrorLog.create(
          location: "#{self.class}.amount_for",
          message: 'Limit amount could not be fetched for this object type',
          data: {
            period: period,
            limit_type: limit_type
          },
          escalation: 'sre',
          source: obj
        )
      end
      get_limited_amount
    end

    def account
      if obj.is_a?(Account)
        obj
      elsif obj.is_a?(Card)
        obj.account
      else
        nil
      end
    end

    def bank
      return @bank if @bank
      @bank = account&.bank

      unless @bank
        raise LimitNotFoundError.new(
                "Account ##{obj.id} does not have a bank to check"
              )
      end
      @bank
    end

    def get_limited_amount
      if override&.applicable?
        return override.amount_in_cents
      else
        field = "#{account.risk_score}_#{period}_#{limit_type}_limit"

        if bank.respond_to?(field.to_sym)
          bank.send(field)
        else
          raise LimitNotFoundError.new(
                  "Bank ##{bank.id} does not define #{field}"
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
