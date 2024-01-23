module AccountOwnerships
  class FraudCalculationJob < ActiveJob::Base
    queue_as :low

    def perform(user_id:, account_id:)
      account_ownership =
        AccountOwnership.find_by(user_id: user_id, account_id: account_id)

      unless account_ownership.present?
        ErrorLog.create(
          message: 'Could not calculate fraud risk: AccountOwnership not found',
          location: "#{self}#perform",
          data: {
            user_id: user_id,
            account_id: account_id
          }
        )
        return
      end

      account_ownership.update(
        AccountOwnerships::FraudRiskCalculator.new(
          user: account_ownership.user,
          account: account_ownership.account
        ).averages
      )
    end
  end
end
