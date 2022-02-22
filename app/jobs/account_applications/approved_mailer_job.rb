module AccountApplications
  class ApprovedMailerJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      account = Account.find(id)

      if account.funding_initiated?
        account.users.map do |user|
          AccountApplicationMailer.approved(
            user,
            account: account,
            needs_funding: false
          ).deliver
        end
      else
        AccountApplicationMailer.approved(user, account: account).deliver
      end
    end
  end
end
