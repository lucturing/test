module Mailers
  class SendJulyTosUpdateJob < ActiveJob::Base
    queue_as :low

    def perform(user_id: nil)
      if user_id
        user = User.find_by(id: user_id)
        return if user.blank?
        UserMailer.july_tos_mailer(user: user).deliver
      else
        User.open_account_owner_ids.map do |id|
          Mailers::SendJulyTosUpdateJob.perform_later(user_id: id)
        end
      end
    end
  end
end
