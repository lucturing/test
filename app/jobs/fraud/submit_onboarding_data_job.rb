module Fraud
  class SubmitOnboardingDataJob < ActiveJob::Base
    queue_as :low

    def perform(user_id: nil)
      if user_id.present?
        user = User.find_by(id: user_id)
        raise SafeJobRetryError unless user.present?

        return if user.profile.ssn_token.blank?

        unless Fraud::SubmitOnboardingData.new(user: user).process
          raise SafeJobRetryError
        end
      else
        User
          .joins(:accounts)
          .where(
            fraud_synced_at: nil,
            accounts: {
              closed_at: nil,
              bank_client: Vault::Client::TP_FBO_KEY
            }
          )
          .pluck(:id)
          .each { |user_id| self.class.perform_later(user_id: user_id) }
      end
    end
  end
end
