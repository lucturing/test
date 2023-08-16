module Automatable
  extend ActiveSupport::Concern

  included do
    has_many :automation_disbursements, as: :target
    has_many :targeting_automation_instances,
             through: :automation_disbursements,
             source: :source,
             source_type: 'AutomationInstance'
    has_many :targeting_automation_rules,
             through: :automation_disbursements,
             source: :source,
             source_type: 'AutomationRule'
  end
end
