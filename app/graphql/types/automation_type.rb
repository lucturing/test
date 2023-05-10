module Types
  class AutomationType < BaseObject
    description 'Automations'

    field :paychecks, [Types::PaycheckType], null: true
    field :smart_bills, [Types::BillType], null: true
    field :errors, [Types::ErrorType], null: true
  end
end
