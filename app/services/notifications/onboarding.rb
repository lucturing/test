module Notifications
  class Onboarding < Notifications::BaseSubscription
    subscribe to: Notifications::Event::ACCOUNT_APPROVED do |payload|
      user = User.find(payload.user_id)
      account = Account.find(payload.account_id)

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

    subscribe to: Notifications::Event::FIRST_DEPOSIT_PROCESSED do |payload|
      user = payload.user
      account = payload.account
      transfer = payload.transfer

      unless has_been_notified?(
               user,
               Activity::Transfers::FirstDepositProcessed::EVENT
             )
        ActivityEvent.create(
          event: Activity::Transfers::FirstDepositProcessed::EVENT,
          user: user,
          meta: {
            id: account.id,
            transfer_id: transfer.id
          }
        )
      end
    end

    def self.primary_user?(user, account)
      user.id == account.users.find_by(user_type: 'primary')&.id
    end

    def self.has_been_notified?(user, event)
      ActivityEvent.exists?(user: user, event: event)
    end
  end
end
