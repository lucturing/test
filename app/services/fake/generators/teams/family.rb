module Fake
  module Generators
    module Teams
      class Family < Base
        attr_reader :bank_client,
                    :name,
                    :users,
                    :person_applications,
                    :account_application,
                    :submitter,
                    :teams

        def initialize(
          name: Faker::Games::DnD.monster.pluralize,
          bank_client: Vault::Client::TP_FBO_KEY
        )
          @bank_client = bank_client
          @name = name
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
        end

        def create_users
          @users = [
            create_user(primary: true),
            create_user,
            create_user,
            create_user
          ]
          create_team
        end

        def submit_account_application
          @submitter =
            AccountApplications::FamilySubmitter.new(
              person_applications: person_applications,
              team_id: teams.first.id
            )
          submitter.process
          @account_application = submitter.account_application
        end

        def submit_person_applications
          pa_submitters =
            users.map do |user|
              PersonApplications::Submitter.new(
                person_application:
                  user.person_applications.create(bank_client: bank_client)
              )
            end

          if pa_submitters.map(&:process).any? { |r| r == false }
            raise "Person Application submission failed for users (#{
                    users.pluck(:id).join(', ')
                  })"
          end
          @person_applications = pa_submitters.map(&:pa)
        end
      end
    end
  end
end
