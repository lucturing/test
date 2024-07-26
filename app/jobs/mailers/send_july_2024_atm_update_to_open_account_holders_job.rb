module Mailers
  class SendJuly2024AtmUpdateToOpenAccountHoldersJob < ActiveJob::Base
    queue_as :low

    def perform(user_id: nil)
      if user_id
        user = User.find_by(id: user_id)
        return if user.blank?

        AccountMailer.july_2024_atm_update(user:).deliver_now
      else
        User.open_account_owner_ids.map do |id|
          Mailers::SendJuly2024AtmUpdateToOpenAccountHoldersJob.perform_later(
            user_id: id
          )
        end
      end
    end
  end
end
