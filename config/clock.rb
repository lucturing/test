require 'clockwork'
require './config/boot'
require './config/environment'

module Clockwork
  every(5.seconds, 'Websocket Updates', tz: 'UTC') do
    # first argument - name of subscription, snake or camelcase
    # second argument - data to return to the subscription
    # third argument - scope used by subscription_scope (we use current_user.id)
    Rails.logger.debug("running update")
    WasabiSchema.subscriptions.trigger('time_and_color', {}, {
      color: 'red',
      current_user_name: 'Clock name',
      is_update: true,
      time: Time.now.utc.iso8601
    }, scope: 11)
    Rails.logger.debug("ran update")
  end

  every(1.hour, 'Hourly Maintenance Tasks', at: '*:00', tz: 'UTC') do
    Maintenance::Tasks.new.run_hourly
  end

  every(1.day, 'Daily Maintenance Tasks', at: '05:00', tz: 'EST') do
    Maintenance::Tasks.new.run_daily
  end

  every(10.minutes, 'Account Updates', at: ['**:00', '**:20', '**:40'], tz: 'UTC') do
    Maintenance::Tasks.new.run_account_updates
  end
end
