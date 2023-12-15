module Users
  class TaxAddressConfirmationJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        user = User.find(id)
        AccountMailer.tax_address_confirmation(user: user).deliver
      else
        AccountOwnership
          .where(account: Account.eligible_for_1099_this_year)
          .distinct(:user_id)
          .pluck(:user_id)
          .map do |user_id|
            Users::TaxAddressConfirmationJob.perform_later(id: user_id)
          end
      end
    end
  end
end
