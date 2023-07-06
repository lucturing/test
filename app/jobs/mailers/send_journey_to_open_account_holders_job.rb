module Mailers
  class SendJourneyToOpenAccountHoldersJob < ActiveJob::Base
    queue_as :low

    def perform(user_id: nil, journey_name:)
      holidate = Date.current + 4.days
      return false if holidate.on_weekend?
      return false unless holidate.bank_holiday?

      if user_id
        user = User.find_by(id: user_id)
        return if user.blank?
        Mailchimp::Journeys.new(user: user, journey_name: journey_name).process
      else
        User.open_account_owner_ids.map do |id|
          Mailers::SendJourneyToOpenAccountHoldersJob.perform_later(
            user_id: id,
            journey_name: journey_name
          )
        end
      end
    end
  end
end
