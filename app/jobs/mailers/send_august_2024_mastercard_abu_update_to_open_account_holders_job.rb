module Mailers
  class SendAugust2024MastercardAbuUpdateToOpenAccountHoldersJob < ActiveJob::Base
    queue_as :low

    def perform(user_id: nil)
      if user_id
        user = User.find_by(id: user_id)
        return if user.blank?

        AccountMailer.august_2024_mastercard_abu_update(user:).deliver_now
      else
        User.open_account_owner_ids.map do |id|
          Mailers::SendAugust2024MastercardAbuUpdateToOpenAccountHoldersJob.perform_later(
            user_id: id
          )
        end
      end
    end
  end
end
