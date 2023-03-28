module Fake
  module Generators
    module Teams
      class Joint < Base
        attr_reader :primary,
                    :partner,
                    :user_count,
                    :bank_client,
                    :teams,
                    :name,
                    :users,
                    :pa_submitters,
                    :person_applications,
                    :account_application,
                    :aa_submitter

        def initialize(
          name: "#{Faker::Games::SuperMario.character} & #{Faker::Games::SuperMario.character}",
          bank_client: Vault::Client::TP_FBO_KEY
        )
          @bank_client = bank_client
          @name = name
          @teams = []
        end

        def email_prefix
          'j'
        end

        def generate
          create_users
          submit_person_applications
          submit_account_application
          poll_for_approval
        end

        def create_users
          @primary = create_user(primary: true)
          @partner = create_user
          @users = [primary, partner]
          Relationship.create_couple(
            user: primary,
            partner: partner,
            status: 'dating'
          )
          create_team
        end

        def submit_account_application
          @aa_submitter =
            AccountApplications::Submitter.new(
              user_application: person_applications.first,
              partner_application: person_applications.last,
              team_id: teams.first.id,
              skip_notifications: false,
              automatically_issue_cards: false
            )
          aa_submitter.process
          @account_application = aa_submitter.account_application
        end

        def submit_person_applications
          @pa_submitters =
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
