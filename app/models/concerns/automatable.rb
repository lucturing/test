module Automatable
  extend ActiveSupport::Concern

  included do
    has_many :automation_disbursements, as: :target
    has_many :targeting_payday_instances,
             through: :automation_disbursements,
             source: :source,
             source_type: 'PaydayInstance'
    has_many :targeting_paycheck_rules,
             through: :automation_disbursements,
             source: :source,
             source_type: 'PaycheckRule'
  end
end
