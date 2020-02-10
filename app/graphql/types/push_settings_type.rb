module Types
  class PushSettingsType < BaseObject
    description "A user's push settings"

    field :push_balance_updates, Boolean, null: true
    field :push_new_charges, Boolean, null: true
    field :push_partner_alerts, Boolean, null: true

  end
end
