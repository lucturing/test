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
        elsif app.status == 'manual_review'
          SubmissionJob.set(wait_until: 5.minutes.from_now).perform_later(
            id: id
          )
        end
      else
        if app
          raise InvalidAccountApplicationError.new(
                  "AccountApplication ##{app.id} is not valid: #{
                    app.missing_submission_keys.join(', ')
                  } must be present"
                )
        else
          raise InvalidAccountApplicationError.new(
                  "AccountApplication ##{id} does not exist"
                )
        end
      end
    end
  end
end
