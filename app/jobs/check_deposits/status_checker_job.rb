module CheckDeposits
  class StatusCheckerJob < ActiveJob::Base
    queue_as :urgent

    def perform(id: nil)
      if id
        check_deposit = CheckDeposit.find_by(id: id)
        if check_deposit
          CheckDeposits::Updater.new(check_deposit: check_deposit).process
        end
      else
        CheckDeposit.enqueue_status_updates
      end
    end
  end
end
