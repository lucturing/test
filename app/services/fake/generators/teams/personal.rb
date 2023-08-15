module Fake
  module Generators
    module Teams
      class Personal < Base
        attr_reader :bank_client, :teams, :users, :account_application

        def initialize(bank_client: Vault::Client::TP_FBO_KEY)
          @bank_client = bank_client
          @teams = []
        end

        def email_prefix
          'i'
        end

        def generate
          @users = [create_user(primary: true)]
          creator =
            PersonApplications::Creator.new(
              user: users.first,
              kyc_model: Alloy::Utils::ZETA_MODEL
            )
          creator.process
          submitter =
            AccountApplications::Creators::Standard.new(
              person_applications: [creator.person_application],
              account_type: ::Account::INDIVIDUAL_TYPE,
              async_submit: false
            )
          submitter.process
          @account_application = submitter.account_application
          poll_for_approval
          @teams << account_application.account.team
        end
      end
    end
  end
end
