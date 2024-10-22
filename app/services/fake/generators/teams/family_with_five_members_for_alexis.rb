module Fake
  module Generators
    module Teams
      class FamilyWithFiveMembersForAlexis < Base
        attr_reader :bank_client,
                    :name,
                    :users,
                    :person_applications,
                    :account_application,
                    :submitter,
                    :teams,
                    :status_to_force,
                    :not_team_member

        def initialize(
          name: nil,
          bank_client: Vault::Client::TP_FBO_KEY,
          status_to_force: nil,
          not_team_member: false
        )
          @bank_client = bank_client
          @name = name || random_team_name

          @status_to_force = status_to_force
          @not_team_member = not_team_member
          @teams = []
        end

        def email_prefix
          'f'
        end

        def generate
          create_users
          submit_person_applications
          submit_account_application
          poll_for_approval
          teams.each do |team|
            TeamFeature.set_up_for(team)
          end
        end

        def create_users
          @users = [
            create_user(primary: true),
            create_user,
            create_user,
            create_user,
            create_user
          ]
          create_team
        end

        def submit_account_application
          @submitter =
            AccountApplications::Creators::Standard.new(
              person_applications:,
              team_id: teams.first.id,
              account_type: ::Account::JOINT_TYPE,
              async_submit: false
            )
          submitter.process
          @account_application = submitter.account_application
        end

        def submit_person_applications
          @person_applications = []
          users.map do |user|
            creator =
              PersonApplications::Creator.new(
                user:,
                bank_client:,
                kyc_model:
                  ENV.fetch('JOINT_KYC_MODEL', Alloy::Utils::ZETA_JOURNEY_V1)
              )
            creator.process
            @person_applications << creator.person_application
          end

          if @person_applications.select { |pa| pa.external_id.nil? }.present?
            raise "Person Application submission failed for users (#{
                    users.pluck(:id).join(', ')
                  })"
          end
          @person_applications
        end
      end
    end
  end
end
