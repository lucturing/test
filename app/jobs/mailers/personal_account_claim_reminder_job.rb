module Mailers
  class PersonalAccountClaimReminderJob < ActiveJob::Base
    queue_as :low

    def perform(user_id: nil)
      @user = User.find(user_id) if user_id.present?

      if user.present?
        send_reminder
      else
        remindable_user_ids.each do |u_id|
          self.class.perform_later(user_id: u_id)
        end
      end
    end

    private

    attr_reader :user

    def send_reminder
      begin
        return if user.accounts.individual.open.exists?

        IdempotencyKey.create(
          key: "#{UserFeature::PERSONAL_ACCOUNT}-reminder-for-user-#{user.id}",
          location: self.class.name,
          user_id: user.id
        )
        PersonalAccountMailer.allow_list_reminder(user: user).deliver
      rescue ActiveRecord::RecordNotUnique
        nil
      end
    end

    def remindable_user_ids
      @remindable_user_ids ||=
        begin
          users =
            ::UserFeature
              .find_by(name: UserFeature::PERSONAL_ACCOUNT)
              .enabled_users
              .where('activated_at::DATE = ?', 5.days.ago.to_date)
              .left_joins(:accounts)
          users
            .where.not(accounts: { account_type: Account::INDIVIDUAL_TYPE })
            .or(users.where(accounts: { id: nil }))
        end.pluck(:id)
    end
  end
end
