module Users
  class BackfillSubaccountPositionsJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        user = User.find(id)
        return unless user.preferences['goalsSort'].present?

        user.preferences['goalsSort'].map do |account_id, positions|
          positions.each_with_index do |goal_id, position|
            subaccount = user.subaccounts.find_by(id: goal_id)
            next unless subaccount
            SubaccountUserPreference
              .find_or_initialize_by(
                user_id: user.id,
                subaccount_id: subaccount.id
              )
              .update(position: position)
          end
          user
            .subaccounts
            .where.not(
              id: user.reload.subaccount_user_preferences.pluck(:subaccount_id)
            )
            .map do |sa|
              SubaccountUserPreference
                .find_or_initialize_by(user_id: user.id, subaccount_id: sa.id)
                .update(position: 100)
            end
        end
      else
        User
          .all
          .pluck(:id)
          .map do |user_id|
            BackfillSubaccountPositionsJob.perform_later(id: user_id)
          end
      end
    end
  end
end
