module FraudLimitable
  extend ActiveSupport::Concern

  included do
    has_many :limit_restrictions, as: :limited_object

    def limit_restriction_for(period:, limit_type:)
      obj = find_lre_for(period: period, limit_type: limit_type)

      if !obj && self.is_a?(Account)
        Limits::Upserter.new(limited_object: self).process
        obj = find_lre_for(period: period, limit_type: limit_type)
      end

      obj
    end

    private

    def find_lre_for(period:, limit_type:)
      LimitRestriction.find_by(
        period: period,
        limit_type: limit_type,
        limited_object: self
      )
    end
  end
end
