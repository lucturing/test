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
        device_token = current_user.device_tokens.create(token: token, env: ENV['SERVER_ENV'], active: true)
      end

      { ok: device_token.persisted? }
    end
  end
end
