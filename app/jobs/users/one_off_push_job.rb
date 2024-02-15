module Users
  class OneOffPushJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        return if id == 7 || id == 8
        user = User.find_by(id: id)

        PushNotifications::Creator.new(
          user: user,
          title: 'Free Tax Filing! 💸',
          body:
            'Tax season is in full swing! File your taxes for free with Zeta today.',
          event: 'taxes_plus',
          no_rollup: true,
          priority: 'high',
          meta: {
            grouping: 'taxes_plus',
            fte: true
          }
        ).create
      else
        AccountOwnership
          .joins(:account)
          .where(
            account: {
              status: 'open',
              close_requested_at: nil,
              closed_at: nil,
              interest_eligible: true
            }
          )
          .where.not(
            user_id:
              TaxFiling
                .where(year: TaxFiling.current_filing_year)
                .pluck(:user_id)
          )
          .distinct(:user_id)
          .pluck(:user_id)
          .map { |id| Users::OneOffPushJob.perform_later(id: id) }
      end
    end
  end
end
