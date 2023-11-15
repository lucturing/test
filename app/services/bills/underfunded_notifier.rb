module Bills
  class UnderfundedNotifier
    attr_reader :bill

    delegate :account, to: :bill
    delegate :team, to: :account

    def initialize(bill:)
      @bill = bill
    end

    def notify
      return unless team.feature_enabled?(TeamFeature::SMARTER_ALERTS)
      return unless bill.underfunded_breadline?

      zeta_team_members.each do |user|
        ActivityEvent.create(
          user: user,
          event: Activity::Bills::Underfunded::EVENT,
          meta: {
            bill_id: bill.id,
            team_id: team.id
          }
        )
      end
    end

    private

    def zeta_team_members
      @zeta_team_members ||= account.owners.select(&:team_member?)
    end
  end
end
