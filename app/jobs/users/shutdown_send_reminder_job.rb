module Users
  class ShutdownSendReminderJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        user = User.find(id)
        return unless user.persisted?
        return if user.accounts.open.empty?

        UserMailer.sunset_reminder(user:).deliver
      else
        User.open_account_owners.pluck(:id).map do |id|
          Users::ShutdownSendReminderJob.perform_later(id:)
        end

      end
    end
  end
end
