module FboMigration
  class AccountCreator
    class SsnMismatchError < StandardError; end
    class MissingOptIn < StandardError; end
    class ApplicationSubmitFailed < StandardError; end

    attr_reader :errors, :address_changes

    def initialize(miser_account:)
      @miser_account = miser_account
      @users = miser_account.users
      @errors = []
      @person_applications = []
      @address_changes = []
    end

    def process
      mark_migrations_started
      set_ssn_token_on_profile
      check_addresses
      submit_person_applications
      submit_account_application
      schedule_team_creation
      feed_the_bird
      true
    rescue MissingOptIn,
           SsnMismatchError,
           ApplicationSubmitFailed,
           Migratable::InvalidMigration,
           ::Treasury::Errors::PersonApplicationError => e
      errors << e
      false
    end

    private

    attr_reader :miser_account,
                :users,
                :person_applications,
                :account_application

    def mark_migrations_started
      miser_account.start_migration_to!
      miser_account.team.start_migration_to!
    end

    def set_ssn_token_on_profile
      users.each do |u|
        if u.fbo_pending_migration.blank?
          raise MissingOptIn, "User ##{u.id} has not opted in to FBO account"
        end

        if u.profile.ssn_last_4 != u.fbo_pending_migration.ssn_last_4
          raise SsnMismatchError,
                "User ##{u.id} has mismatched SSN last 4, aborting migration"
        end
        u.profile.update!(ssn_token: u.fbo_pending_migration.ssn_token)
      end
    end

    def check_addresses
      users.each do |u|
        @address_changes << u if u.fbo_pending_migration.information_updated?
      end
    end

    def submit_person_applications
      if person_applications.empty?
        pa_submitters.each(&:process)
        @person_applications = pa_submitters.map(&:pa)
      end
    end

    def submit_account_application
      account_application_submitter.process
      @account_application = account_application_submitter.account_application
      if account_application.tp_id.blank?
        raise ApplicationSubmitFailed,
              "AccountApplication ##{
                account_application.id
              } was not submitted to TP."
      end
    end

    def account_application_submitter
      @account_application_submitter ||=
        AccountApplications::Submitter.new(
          user_application: person_applications.first,
          partner_application: person_applications.last
        )
    end

    def schedule_team_creation
      FboMigration::TeamCreatorJob.set(wait: 2.minutes).perform_later(
        account_application_id: account_application.id
      )
    end

    def feed_the_bird
      Canary::Feeder.trigger(
        'fbo_migrations.account_migration_checker',
        {
          id: account_application.id,
          previous_account_id: miser_account.id,
          async: true,
          wait_until: 5.minutes.from_now
        }
      )
    end

    def pa_submitters
      @pa_submitters ||=
        users.map do |user|
          PersonApplications::Submitter.new(
            person_application:
              user.person_applications.create(
                bank_client: Vault::Client::TP_FBO_KEY
              ),
            submission_params: pa_submission_params(user)
          )
        end
    end

    def pa_submission_params(user)
      migration = user.fbo_pending_migration
      address = OpenStruct.new(migration.address_fields)
      {
        citizenship: user.profile.citizenship,
        date_of_birth: user.profile.date_of_birth,
        email_address: user.email,
        first_name: user.profile.legal_first_name || user.first_name,
        last_name: user.last_name,
        middle_name: nil,
        phone_number: user.phone_number,
        physical_address: {
          street_line_1: address.street_address_1,
          street_line_2: address.street_address_2,
          city: address.city,
          state: address.state,
          postal_code: address.zipcode
        },
        tin: user.profile.ssn_token,
        userdata: { user_id: user.id }
      }.tap do |params|
        if address.mailing_street_address_1.present?
          params[:mailing_address] = {
            street_line_1: address.mailing_street_address_1,
            street_line_2: address.mailing_street_address_2,
            city: address.mailing_city,
            state: address.mailing_state,
            postal_code: address.mailing_zipcode
          }
        end
      end
    end
  end
end
