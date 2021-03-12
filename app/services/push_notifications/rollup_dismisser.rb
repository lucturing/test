module PushNotifications
  class RollupDismisser
    attr_accessor :rollup, :errors

    # bill_reserve_changed √
    # category_tracking_warning √
    # check_deposit_error √
    # check_deposit_returned √
    # new_admin_comment √
    # new_comment √
    # goal_milestone_reached √
    # goal_recurring_transfer_created √
    # goal_target_reached √
    # holiday_new_years_day √
    # holiday_valentines_day
    # transfer_errored
    # transfer_returned
    # anniversary
    # birthday
    # partner_claimed

    def initialize(rollup_id:)
      @rollup = PushRollup.includes(:push_events).find_by(id: rollup_id)
      @errors = []
    end

    def dismiss
      if rollup.blank?
        @errors << 'Push event rollup could not be found.'
        return false
      end

      rollup.push_events.each do |push_event|
        alert_id = push_event.meta.fetch('alert_id', nil)
        next unless alert_id
        Alert.find_by(id: alert_id)&.dismiss!
      end
    end
  end
end
