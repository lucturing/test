module FraudLimitable
  extend ActiveSupport::Concern

  included do
    has_many :limit_restrictions, as: :limited_object

    def limit_restriction_for(period:, limit_type:)
      obj = find_lre_for(period: period, limit_type: limit_type)

      if !obj && self.is_a?(Account)
        Accounts::LimitsSetup.new(account: self).process
        obj = find_lre_for(period: period, limit_type: limit_type)
      end

      obj
    end

    private

    def find_lre_for(period:, limit_type:)
      limit_restrictions.active.find_by(period: period, limit_type: limit_type)
    end
  end
end
