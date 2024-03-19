module Accounts
  class CloseVerifierJob < ActiveJob::Base
    queue_as :ultralow

    def perform(id:)
      account = Account.find_by(id: id)
      account.update_from_tp
      unless account.status == 'closed' &&
               account.tp_data(force_refresh: true).status == 'closed'
        Canary::Escalations::Sre.notify(
          'Account for Closure has not closed',
          { location: "#{self}#perform", account_id: id }
        )
      end
    end
  end
end
