module AccountApplications
  class SubmissionJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      app = AccountApplication.find_by(id: id)

      if app && app.valid_for_submission?
        app.update_tp_status

        if app.reload.status.in?(%w[unsubmitted submitted processing])
          SubmissionJob.set(wait_until: 2.seconds.from_now).perform_later(
            id: id
          )
        end
      else
        raise InvalidAccountApplicationError.new(
                "AccountApplication ##{app.id} is not valid: #{
                  app.missing_submission_keys.join(', ')
                } must be present"
              )
      end
    end
  end
end
