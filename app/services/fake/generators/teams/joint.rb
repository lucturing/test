module Fake
  module Generators
    module Teams
      class Joint < Base
        attr_reader :user_count,
                    :bank_client,
                    :teams,
                    :name,
                    :users,
                    :pa_submitters,
                    :person_applications,
                    :account_application,
                    :aa_submitter,
                    :include_individual_accounts,
                    :status_to_force,
                    :not_team_member

        def initialize(
          name: nil,
          bank_client: Vault::Client::TP_FBO_KEY,
          include_individual_accounts: false,
          status_to_force: nil,
          not_team_member: false
        )
          @bank_client = bank_client
          @name = name || random_team_name
          @include_individual_accounts = include_individual_accounts
          @status_to_force = status_to_force
          @not_team_member = not_team_member
          @teams = []
        end

        def email_prefix
          'jp'
        end

        def generate
          create_users
          submit_person_applications
          submit_joint_account_application
          poll_for_approval
          submit_personal_account_applications if include_individual_accounts
          teams.each do |team|
            TeamFeature.set_up_for(team)
          end
        end

        def create_users
          @users = [create_user(primary: true), create_user]
          Relationship.create_couple(
            user: users.first,
            partner: users.last,
            status: 'dating'
          )
          create_team
        end

        def submit_personal_account_applications
          users.map do |user|
            submitter =
              AccountApplications::Creators::Standard.new(
                person_applications: [user.reload.person_applications.last],
                account_type: ::Account::INDIVIDUAL_TYPE,
                async_submit: false
              )
            submitter.process
            @account_application = submitter.account_application
            poll_for_approval
            @teams << account_application.account.team
          end
        end

        def submit_joint_account_application
          @aa_submitter =
            AccountApplications::Creators::Standard.new(
              person_applications:,
              team_id: teams.first.id,
              skip_notifications: false,
              account_type: ::Account::JOINT_TYPE,
              async_submit: false
            )
          aa_submitter.process
          @account_application = aa_submitter.account_application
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
