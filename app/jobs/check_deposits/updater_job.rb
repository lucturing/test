module CheckDeposits
  class UpdaterJob < ActiveJob::Base
    queue_as :urgent

    def perform(id: nil, retry_until_submitted: false)
      if id
        check_deposit = CheckDeposit.find_by(id: id)
        if check_deposit
          CheckDeposits::Updater.new(check_deposit: check_deposit).process
          if retry_until_submitted
            unless check_deposit.tp_status.in?(CheckDeposit::SUBMITTED_STATUSES)
              CheckDeposits::UpsterJob.perform_later(
                id: id,
                retry_until_submitted: retry_until_submitted
              )
            end
          end
        end
      else
        CheckDeposit.enqueue_status_updates
      end
    end
  end
end
