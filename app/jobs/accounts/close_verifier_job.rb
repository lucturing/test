module Accounts
  class CloseVerifierJob < ActiveJob::Base
    queue_as :urgent

    def perform(id:)
      account = Account.find_by(id: account_id)

      unless account.tp_data(force_refresh: true).status == 'closed'
        Canary::Escalations::Sre.notify(
          'Account for Closure has not closed',
          { location: "#{self}#perform", account_id: id }
        )
      end
    end
  end
end
