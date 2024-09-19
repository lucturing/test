module Users
  class OneOffPushJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        user = User.find_by(id:)
        return unless user.push_tokens.present?

        return if user.accounts.any?(&:is_vip?)

        PushNotifications::Creator.new(
          user:,
          title: 'Bring the fam! 🏡',
          body:
            'With Members+ you can now add up to 5 members to your account. Share the love and simplify family budgeting with Zeta.',
          event: 'members_plus',
          no_rollup: true,
          priority: 'high',
          meta: {
            grouping: 'zetaplus'
          }
        ).create
      else
        account_ids = MonthlyAccountSnapshot.where(
          month: 9, year: 2024,
          is_vip: false
        ).joins(:account).where(
          account: {
            status: 'open', close_requested_at: nil
          }
        ).pluck(:account_id)

        AccountOwnership.where(account_id: account_ids).distinct(:user_id).pluck(:user_id).map do |id|
          Users::OneOffPushJob.perform_later(id:)
        end
      end
    end
  end
end
