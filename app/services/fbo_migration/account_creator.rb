module FboMigration
  class AccountCreator
    class SsnMismatchError < StandardError; end

    attr_reader :errors

    def initialize(miser_account:)
      @miser_account = miser_account
      @users = miser_account.users
      @errors = []
      @person_applications = []
    end

    def process
      set_ssn_token
      log_new_address_info
      submit_person_applications
      submit_account_application
      create_team
      true
    rescue SsnMismatchError, ::Treasury::Errors::PersonApplicationError => e
      errors << e
      false
    end

    private

    attr_reader :miser_account,
                :users,
                :person_applications,
                :account_application

    def set_ssn_token
      users.each do |u|
        if u.profile.ssn_last_4 != u.fbo_pending_migration.ssn_last_4
          raise SsnMismatchError,
                "User ##{u.id} has mismatched SSN last 4, aborting migration"
        end
        u.profile.update!(ssn_token: u.fbo_pending_migration.ssn_token)
      end
    end

    def log_new_address_info
      users.each do |u|
        if u.fbo_pending_migration.information_updated?
          # raise to CX/at least log so I can slack emily
          puts "Hey it's a different!"
        end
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
    end

    def account_application_submitter
      @account_application_submitter ||=
        AccountApplications::Submitter.new(
          user_application: person_applications.first,
          partner_application: person_applications.last
        )
    end

    def create_team
      retry_count = 0
      while account_application.reload.account.blank? && retry_count < 5
        AccountApplications::Updater.new(
          account_application: account_application
        ).process
        retry_count += 1
      end
      raise 'no account :(' if account_application.account.blank?
      Teams::Creator.new(
        name: "#{users.first.teams.first.name} (New)",
        members: users,
        accounts: [],
        creator: users.first
      ).create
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
      {
        citizenship: user.profile.citizenship,
        date_of_birth: user.profile.date_of_birth,
        email_address: user.email,
        first_name: user.profile.legal_first_name || user.first_name,
        last_name: user.last_name,
        middle_name: nil,
        phone_number: user.phone_number,
        physical_address: {
          street_line_1: migration.street_address_1,
          street_line_2: migration.street_address_2,
          city: migration.city,
          state: migration.state,
          postal_code: migration.zipcode
        },
        tin: user.profile.ssn_token,
        userdata: { user_id: user.id }
      }.tap do |params|
        if migration.mailing_street_address_1.present?
          params[:mailing_address] = {
            street_line_1: migration.mailing_street_address_1,
            street_line_2: migration.mailing_street_address_2,
            city: migration.mailing_city,
            state: migration.mailing_state,
            postal_code: migration.mailing_zipcode
          }
        end
      end
    end
  end
end
