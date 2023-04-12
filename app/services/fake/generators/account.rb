module Fake
  module Generators
    DEFAULT_PASSWORD = 'Test1234'
    class Account
      attr_reader :primary,
                  :partner,
                  :user_count,
                  :bank_client,
                  :team,
                  :name,
                  :users,
                  :pa_submitters,
                  :person_applications,
                  :account_application,
                  :aa_submitter

      def initialize(name: 'Demo', bank_client: Vault::Client::TP_FBO_KEY)
        @bank_client = bank_client
        @name = name
      end

      def generate
        create_users
        submit_person_applications
        submit_account_application
        poll_for_approval
      end

      def poll_for_approval
        count = 10

        while count > 0 &&
                (
                  account_application.reload.status != 'approved' ||
                    account_application.reload.account.blank?
                )
          sleep 8
          AccountApplications::Updater.new(
            account_application: account_application
          ).process

          count -= 1
        end

        account_application.account.presence || account_application
      end

      private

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

      def create_team
        @team =
          begin
            creator =
              Teams::Creator.new(members: users, name: name, creator: primary)
            creator.create
            creator.result
          end
      end

      def submit_account_application
        @aa_submitter =
          AccountApplications::Creator.new(
            person_applications: [
              person_applications.first,
              person_applications.last
            ],
            team_id: team.id,
            skip_notifications: false,
            account_type: Account::JOINT_TYPE
          )
        aa_submitter.process
        @account_application = aa_submitter.account_application
      end

      def submit_person_applications
        @person_applications = []
        users.map do |user|
          creator =
            PersonApplications::Creator.new(
              user: user,
              bank_client: bank_client,
              kyc_model: Alloy::Utils::ZETA_MODEL
            )
          creator.process
          creator.person_application
        end

        if @person_applications.select { |pa| pa.external_id.nil? }.present?
          raise "Person Application submission failed for users (#{
                  users.pluck(:id).join(', ')
                })"
        end
        @person_applications
      end

      def create_user(primary: false)
        User.transaction do
          info = get_fake_user_info
          pfm_user = create_new_pfm_user(info)
          user =
            User
              .create!(
                pfm_user: pfm_user,
                cohort_id: cohort.id,
                demo: true,
                completed_onboarding_at: Time.current,
                user_type: primary ? 'primary' : 'partner'
              )
              .tap do |u|
                ssn = Faker::IDNumber.valid.gsub(/^./, '1').gsub('-', '')
                u.profile.update!(
                  legal_first_name: info.first_name,
                  ssn_token: TokenId::Ssn.tokenize(ssn).id,
                  ssn_last_4: ssn.last(4),
                  date_of_birth: 18.years.ago - 1.day,
                  street_address_1: info.street_address_1,
                  street_address_2: info.street_address_2,
                  city: info.city,
                  state: info.state,
                  zipcode: info.zipcode,
                  mailing_street_address_1: info.street_address_1,
                  mailing_street_address_2: info.street_address_2,
                  mailing_city: info.city,
                  mailing_state: info.state,
                  mailing_zipcode: info.zipcode
                )
              end
        end
      rescue ActiveRecord
      end

      def get_fake_user_info
        first_name = Faker::Name.first_name
        last_name = Faker::Name.first_name
        address =
          OpenStruct.new(
            street_address_1: Faker::Address.street_address,
            street_address_2: Faker::Address.secondary_address,
            city: Faker::Address.city,
            state: 'CA',
            zipcode: '90210'
          )

        OpenStruct.new(
          email:
            "test+#{first_name.parameterize}#{last_name.first}#{(SecureRandom.random_number * 100).round}@askzeta.com",
          first_name: first_name,
          last_name: last_name,
          phone_number: Faker::PhoneNumber.cell_phone_in_e164.last(10),
          street_address_1: address.street_address_1,
          street_address_2: address.street_address_2,
          city: address.city,
          state: address.state,
          zipcode: address.zipcode
        )
      end

      def create_new_pfm_user(info = get_fake_user_info)
        PfmUser.create!(
          email: info.email,
          password: DEFAULT_PASSWORD,
          first_name: info.first_name,
          phone_number: info.phone_number,
          last_name: info.last_name
        )
      end

      def cohort
        @cohort ||=
          Cohort.first || Cohort.create!(name: 'Cohorty McCohort', active: true)
      end
    end
  end
end
