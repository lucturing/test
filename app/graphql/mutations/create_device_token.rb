module Mutations
  class CreateDeviceToken < BaseMutation
    description 'Create a device token for a user mobile device'

    argument :token, String, required: true
    argument :platform, String, required: false
    argument :name, String, required: false

    field :ok, Boolean, null: true

    def resolve(token:, platform: nil, name: nil)
      return nil unless current_user.present? && !token.nil?
      device_token = current_user.device_tokens.where(token: token).first

      if device_token
        device_token.update(
          active: true,
          platform: platform || device_token.platform,
          name: name || device_token.name
        )
      else
        current_user
          .device_tokens
          .active
          .where(platform: platform)
          .map(&:deactivate!)
        device_token =
          current_user.device_tokens.create(
            token: token,
            env: ENV['SERVER_ENV'],
            active: true,
            platform: platform,
            name: name
          )
        current_user.team_memberships.update_all(
          push_balance_updates: true,
          push_new_charges: true,
          push_partner_alerts: true
        )
      end

      { ok: device_token.persisted? }
    end
  end
end
