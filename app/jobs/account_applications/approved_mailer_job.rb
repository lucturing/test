module AccountApplications
  class ApprovedMailerJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      account = Account.find(id)

      account.users.map do |user|
        if account.account_type == 'joint'
          if account.funding_initiated?
            AccountApplicationMailer.approved(
              user,
              account: account,
              needs_funding: false
            ).deliver
          else
            AccountApplicationMailer.approved(user, account: account).deliver
          end
        else
          AccountApplicationMailer.individual_account_approved(user: user)
            .deliver
        end
      end
    end
  end
end
