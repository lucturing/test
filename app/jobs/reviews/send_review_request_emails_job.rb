module Reviews
  class SendReviewRequestEmailsJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id.present?
        app_review_request = AppReviewRequest.find(id)
        return if app_review_request.processed_at?
        Mailchimp::AppReviewRequester.new(user: app_review_request.user).process
      else
        AppReviewRequest
          .where(processed_at: nil)
          .each do |request|
            next if request.processed_at?
            Mailchimp::AppReviewRequester.new(user: request.user).process
          end
      end
    end
  end
end
