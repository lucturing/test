module AccountApplications
  class ApprovedMailerJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      account = Account.find(id)

      # Specifically use the original account application users
      # so that if an AO joins before this mailer goes, they dont
      # also get it.
      users =
        if account.account_application
          account.account_application&.users
        else
          account.users
        end

      users.map do |user|
        if account.account_type == 'joint'
          AccountApplicationMailer.approved(
            user,
            account: account,
            needs_funding: !account.funding_initiated?
          ).deliver
        else
          AccountApplicationMailer.individual_account_approved(user: user)
            .deliver
        end
      end
    end
  end
end
