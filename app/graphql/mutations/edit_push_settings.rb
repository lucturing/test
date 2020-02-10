module Mutations
  class EditPushSettings < BaseMutation
    argument :push_new_charges, Boolean, required: false
    argument :push_balance_updates, Boolean, required: false
    argument :push_partner_alerts, Boolean, required: false

    field :errors, [Types::ErrorType], null: true
    field :push_settings, Types::PushSettingsType, null: true

    def resolve(**args)
      return OpenStruct.new(
        errors: [error_response('user', 'must be signed in')],
        push_settings: {}
      ) unless current_user

      current_user.push_new_charges = args[:push_new_charges] unless args[:push_new_charges] == nil
      current_user.push_balance_updates = args[:push_balance_updates] unless args[:push_balance_updates] == nil
      current_user.push_partner_alerts = args[:push_partner_alerts] unless args[:push_partner_alerts] == nil
      current_user.save

      OpenStruct.new(
        errors: [],
        push_settings: {
          push_new_charges: current_user.push_new_charges,
          push_balance_updates: current_user.push_balance_updates,
          push_partner_alerts: current_user.push_partner_alerts
        }
      )
    end
  end
end
