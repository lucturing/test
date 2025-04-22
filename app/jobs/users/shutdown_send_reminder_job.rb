module Users
  class ShutdownSendReminderJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        user = User.find(id)
        return unless user.persisted?
        return if user.second_shutdown_notified_at.present?
        return if user.accounts.empty?

        UserMailer.sunset_reminder(user:).deliver
        user.update(second_shutdown_notified_at: Time.current)
      else
        User.open_account_owners.where(second_shutdown_notified_at: nil).pluck(:id).map do |id|
          Users::ShutdownSendReminderJob.perform_later(id:)
        end

      end
    end
  end
end
