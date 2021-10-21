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
        next unless t.transfer.present? && t.transfer.tp_id.present?

        if t.transfer.external_withdrawal?
          activity_events <<
            ActivityEvent.create(
              event: Activity::Transfers::WithdrawalPosted::EVENT,
              user: user,
              meta: {
                id: t.transfer.id
              }
            )
        elsif t.transfer.external_deposit?
          if first_ach_deposit_posted_alert_sent?(t.transfer.involved_account)
            activity_events <<
              ActivityEvent.create(
                event: Activity::Transfers::DepositPosted::EVENT,
                user: user,
                meta: {
                  id: t.transfer.id
                }
              )
          else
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
