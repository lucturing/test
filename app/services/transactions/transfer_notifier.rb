module Transactions
  class TransferNotifier
    attr_reader :activity_events
    def initialize(transactions:, user:)
      @transactions = transactions
      @user = user
      @activity_events = []
    end

    def send_notifications
      transactions.each do |t|
        unless t.transfer.present? && t.transfer.registered_in_external_system?
          next
        end

        if t.transfer.zeta_pay? && t.transfer.zeta_payee.id == user.id
          # This should be created regardless of push notification settings
          activity_events <<
            ActivityEvent.create(
              event: Activity::ZetaPay::Received::EVENT,
              user: user,
              meta: {
                transaction_id: t.id,
                team_id: t.transfer.to.team.id
              }
            )
        elsif t.transfer.external_withdrawal?
          # Avoid creating activity events for new transactions for teams
          # that have opted out of push notifications. If `WithdrawalPosted`
          # activity is updated to send an Alert or other comms, this filter
          # should be removed
          if t.team.push_updates_to?(user: user, type: :push_new_charges)
            activity_events <<
              ActivityEvent.create(
                event: Activity::Transfers::WithdrawalPosted::EVENT,
                user: user,
                meta: {
                  id: t.transfer.id
                }
              )
          end
        elsif t.transfer.external_deposit?
          if first_ach_deposit_posted_alert_sent?(t.transfer.involved_account)
            # This activity event also only sends a push notification as of 7/31/2023
            if t.team.push_updates_to?(user: user, type: :push_new_charges)
              activity_events <<
                ActivityEvent.create(
                  event: Activity::Transfers::DepositPosted::EVENT,
                  user: user,
                  meta: {
                    id: t.transfer.id
                  }
                )
            end
          else
            # This should be created regardless of push notification settings
            t.account.mark_first_ach_deposit_posted
            activity_events <<
              ActivityEvent.create(
                event: Activity::Transfers::FirstDepositPosted::EVENT,
                user: user,
                meta: {
                  id: t.transfer.id
                }
              )
          end
        end
      end

      activity_events
    end

    private

    attr_reader :transactions, :user

    def first_ach_deposit_posted_alert_sent?(account)
      return true if account.first_ach_deposit_posted_at.present?

      Alert.where(
        user: user,
        event: Activity::Transfers::FirstDepositPosted::EVENT
      ).exists?
    end
  end
end
