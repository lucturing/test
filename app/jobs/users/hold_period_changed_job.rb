module Users
  class HoldPeriodChangedJob < ActiveJob::Base
    queue_as :low

    # @todo - remove this once confirmed not necessary anymore
    def perform
      return true # disable this
      Account
        .miser
        .where(created_at: 31.days.ago.beginning_of_day..31.days.ago.end_of_day)
        .includes(:users)
        .each do |account|
          ActivityEvent.create(
            account.users.map do |user|
              {
                user: user,
                event: Activity::Accounts::HoldPeriodChanged::EVENT,
                meta: {
                  async: true,
                  id: account.id
                }
              }
            end
          )
        end
    end
  end
end
