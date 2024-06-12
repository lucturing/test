module Accounts
  class OwnerOnboarder
    attr_reader :account, :user

    def initialize(account:, user:)
      @account = account
      @user = user
    end

    def process
      unless has_been_notified?(user, Activity::Accounts::Approved::EVENT)
        ActivityEvent.create(
          event: Activity::Accounts::Approved::EVENT,
          user: user,
          meta: {
            async: true,
            id: account.id
          }
        )
      end

      unless has_been_notified?(user, Activity::Users::PartnerSendNote::EVENT)
        ActivityEvent.create(
          user: user,
          event: Activity::Users::PartnerSendNote::EVENT,
          meta: {
            async: true,
            id: account.id
          }
        )
      end

      unless has_been_notified?(user, Activity::Goals::CreateFirstGoal::EVENT)
        ActivityEvent.create(
          user: user,
          event: Activity::Goals::CreateFirstGoal::EVENT,
          meta: {
            async: true,
            id: account.id
          }
        )
      end

      Activity::ScheduleJob
        .set(wait: 1.day)
        .perform_later(
          event_name: Activity::Accounts::SetBillReserveReminder::EVENT,
          user_id: user.id,
          meta: {
            id: account.id
          }
        )
    end

    def primary_user?(user, account)
      user.id == account.users.find_by(user_type: 'primary')&.id
    end

    def has_been_notified?(user, event)
      ActivityEvent.exists?(user: user, event: event)
    end
  end
end
