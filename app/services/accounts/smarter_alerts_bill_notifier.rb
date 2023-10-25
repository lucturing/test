module Accounts
  class SmarterAlertsBillNotifier
    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def notify
      unless account.team.feature_enabled?(TeamFeature::SMARTER_ALERTS)
        return false
      end

      eligible_bills.each do |bill|
        zeta_team_members.each do |user|
          ActivityEvent.create(
            user: user,
            event: Activity::Bills::Underfunded::EVENT,
            meta: {
              bill_id: bill.id,
              team_id: account.team.id
            }
          )
        end
      end
    end

    private

    def eligible_bills
      account
        .bills
        .flex
        .not_deleted
        .with_next_outstanding_bill_payment
        .where(
          bill_payments: {
            due_date:
              5.days.from_now.beginning_of_day..5.days.from_now.end_of_day
          }
        )
        .select(&:underfunded_breadline?)
    end

    def zeta_team_members
      account.owners.select(&:team_member?)
    end
  end
end
