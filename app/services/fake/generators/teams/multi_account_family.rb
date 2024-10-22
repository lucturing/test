module Fake
  module Generators
    module Teams
      class MultiAccountFamily < Base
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
          'maf'
        end

        def generate
          @users = [
            create_user(primary: true),
            create_user,
            create_user,
            create_user
          ]
          first_set = [users[0], users[1]]
          second_set = [users[2], users[3]]
          creator =
            ::Teams::Creator.new(
              members: first_set,
              name:,
              creator: first_set.first
            )
          creator.create
          first_team = creator.result
          creator =
            ::Teams::Creator.new(
              members: second_set,
              name: Faker::Games::DnD.monster.pluralize,
              creator: second_set.first
            )
          creator.create
          second_team = creator.result

          @teams = [first_team, second_team]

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

          @submitter =
            AccountApplications::Creators::Standard.new(
              person_applications:
                first_set.map { |u| u.reload.person_applications.last },
              team_id: first_team.id,
              account_type: ::Account::JOINT_TYPE,
              async_submit: false
            )
          submitter.process
          @account_application = submitter.account_application
          poll_for_approval
          @submitter =
            AccountApplications::Creators::Standard.new(
              person_applications:
                second_set.map { |u| u.reload.person_applications.last },
              team_id: second_team.id,
              account_type: ::Account::JOINT_TYPE,
              async_submit: false
            )
          submitter.process
          @account_application = submitter.account_application
          poll_for_approval
          teams.each do |team|
            TeamFeature.set_up_for(team)
          end
          Households::TeamAdder.new(
            household: first_team.reload.household,
            team: second_team.reload
          ).process
        end
      end
    end
  end
end
