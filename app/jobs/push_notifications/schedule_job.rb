module PushNotifications
  class ScheduleJob < ActiveJob::Base
    queue_as :low

    def perform(
      activity_class_name:,
      user_id:,
      title:,
      body:,
      priority: 'default',
      meta: {}
    )
      @activity_class_name = activity_class_name

      return unless activity_class.present?

      user = User.find(user_id)
      return unless activity_class.try(:send_push_to?, user: user)

      PushNotifications::Creator.new(
        user: user,
        title: title,
        body: body,
        event: activity_class::EVENT,
        meta: meta
      ).create
    end

    def activity_class
      @activity_class ||= @activity_class_name&.constantize
    rescue NameError
      nil
    end
  end
end
