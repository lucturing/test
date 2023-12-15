module Users
  class TaxAddressConfirmationJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        user = User.find(id)
        AccountMailer.tax_address_confirmation(user: user).deliver
      else
        Account.eligible_for_1099_this_year.map do |account|
          account.users.map do |user|
            Users::TaxAddressConfirmationJob.perform_later(id: user.id)
          end
        end
      end
    end
  end
end
