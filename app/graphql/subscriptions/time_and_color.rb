module Subscriptions
  class TimeAndColor < BaseSubscription
    argument :color_arg, String, required: false

    field :color, String, null: true
    field :current_user_name, String, null: true
    field :is_update, Boolean, null: false
    field :time, String, null: false

    def subscribe(color_arg: nil)
      response = {
        color: color_arg,
        current_user_name: current_user&.name,
        is_update: false,
        time: Time.now.utc.iso8601
      }
      Rails.logger.debug("returning #{response.inspect}")
      response
    end
  end
end