module Limits
  class BankLimitFinder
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
        return
      end

      finder.amount_in_cents
    end

    private

    def finder
      @finder ||=
        if limit_type == LimitRestriction::MRDC_KEY
          Finders::Dynamic
        else
          Finders::Static
        end.new(obj: obj, limit_type: limit_type, period: period)
    end
  end
end
