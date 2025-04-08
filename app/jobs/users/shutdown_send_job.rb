module Users
  class ShutdownSendJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        user = User.find(id)
        return unless user.persisted?
        return if user.shutdown_notified_at.present?

        if user.accounts.empty?
          unless user.account_applications.manual_review.not_archived.present?
            return
          end

          UserMailer.sunset_without_funds(user:).deliver
          user.update(shutdown_notified_at: Time.current,
                      shutdown_notifier_type: 'sunset_without_funds')

        end

        accounts_with_balance = user.accounts.open.where('last_current_balance > 0')
        accounts_without_balance = user.accounts.open.where('last_current_balance = 0')
        accounts_without_balance_pending_interest = accounts_without_balance.select do |account|
          account.monthly_account_snapshots.find_by(
            month: 3,
            year: 2025
          ).where('interest_amount_in_cents > 0').present?
        end

        with_funds = accounts_with_balance.present? || accounts_without_balance_pending_interest.present?

        if with_funds
          UserMailer.sunset_with_funds(user:).deliver
          user.update(shutdown_notified_at: Time.current,
                      shutdown_notifier_type: 'sunset_with_funds')
        else
          UserMailer.sunset_without_funds(user:).deliver
          user.update(shutdown_notified_at: Time.current,
                      shutdown_notifier_type: 'sunset_without_funds')
        end
      else
        User.open_account_owners.where(shutdown_notified_at: nil).pluck(:id).map do |id|
          Users::ShutdownSendJob.perform_later(id:)
        end
        AccountApplication.not_archived.manual_review.map do |aa|
          aa.users.map do |user|
            next if user.shutdown_notified_at.present?

            if user.is_a?(User) # no companions
              Users::ShutdownSendJob.perform_later(id: user.id)
            end
          end
        end
      end
    end
  end
end
