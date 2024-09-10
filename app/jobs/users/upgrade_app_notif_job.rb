module Users
  class UpgradeAppNotifJob < ActiveJob::Base
    queue_as :low

    def perform(target_app_version: nil, user_id: nil)
      if user_id
        user = User.find(user_id)
        ActivityEvent.create(user:, event: Activity::Users::UpgradeApp::EVENT)
      else
        raise StandardError unless target_app_version.present?

        User.open_account_owners.where('last_app_version < ?',
                                       target_app_version).pluck(:id).each do |user_id|
          Users::UpgradeAppNotifJob.perform_later(user_id:)
        end
      end
    end
  end
end
