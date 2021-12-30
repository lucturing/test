module Maintenance
  class JanuaryDowntimeComingSoonJob < ActiveJob::Base
    queue_as :low

    def perform(account_id: nil)
      if account_id
        a = Account.find_by(id: account_id)
        return unless a
        a.users.map do |user|
          AccountMailer.january_downtime(user: user).deliver
        end
      else
        Account
          .not_closed
          .not_pending_closure
          .pluck(:id)
          .map do |id|
            JanuaryDowntimeComingSoonJob.perform_later(account_id: id)
          end
      end
    end
  end
end
