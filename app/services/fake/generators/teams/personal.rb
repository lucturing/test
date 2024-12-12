module Fake
  module Generators
    module Teams
      class Personal < Base
        attr_reader :bank_client,
                    :teams,
                    :users,
                    :account_application,
                    :status_to_force,
                    :not_team_member

        def initialize(
          bank_client: Vault::Client::TP_FBO_KEY,
          status_to_force: nil,
          not_team_member: false
        )
          @bank_client = bank_client
          @status_to_force = status_to_force
          @not_team_member = not_team_member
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
              kyc_model: ENV.fetch('IND_KYC_MODEL',
                                   Alloy::Utils::ZETA_JOURNEY_V1)
            )
          creator.process
          submitter =
            AccountApplications::Creators::Standard.new(
              person_applications: [creator.person_application],
              account_type: ::Account::INDIVIDUAL_TYPE
            )
          submitter.process(async_submit: false)
          @account_application = submitter.account_application
          poll_for_approval
          @teams << account_application.account.team
        end
      end
    end
  end
end
