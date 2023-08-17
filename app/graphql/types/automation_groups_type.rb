module Types
  class AutomationGroupsType < BaseObject
    description 'Automations'

    field :paychecks,
          [Types::AutomationType],
          null: true,
          deprecation_reason: 'Use automations instead'
    field :automations, [Types::AutomationType], null: true
    field :smart_bills, [Types::BillType], null: true
    field :errors, [Types::ErrorType], null: true
  end
end
