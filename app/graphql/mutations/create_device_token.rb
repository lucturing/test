module Mutations
  class CreateDeviceToken < BaseMutation
    description 'Create a device token for a user mobile device'

    argument :token, String, required: true

    field :ok, Boolean, null: true

    def resolve(token:)
      return nil unless current_user.present? && !token.nil?
      device_token = current_user.device_tokens.where(token: token).first

      if device_token
        device_token.update(active: true)
      else
        device_token =
          current_user.device_tokens.create(
            token: token, env: ENV['SERVER_ENV'], active: true
          )
      end
      current_user.update(
        push_balance_updates: true,
        push_new_charges: true,
        push_partner_alerts: true
      )
      { ok: device_token.persisted? }
    end
  end
end
