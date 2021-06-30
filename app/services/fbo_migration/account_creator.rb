module FboMigration
  class AccountCreator
    class SsnMismatchError < StandardError; end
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
      submit_person_applications
      submit_account_application
      create_team
    rescue SsnMismatchError => e
      errors << e
      false
    end

    private

    attr_reader :miser_account, :users, :person_applications

    def set_ssn_token
      users.each do |u|
        if u.profile.ssn_last_4 != u.fbo_pending_migration.ssn_last_4
          raise SsnMismatchError,
                "User ##{u.id} has mismatched SSN last 4, aborting migration"
        end

        # raise to CX/at least log so I can slack emily

        u.profile.update!(ssn_token: u.fbo_pending_migration.ssn_token)
      end
    end

    def submit_person_applications
      pa_submitters.each(&:process)
      person_applications << pa_submitters.map(&:pa)
    end

    def pa_submitters
      @pa_submitters ||=
        users.map do |user|
          PersonApplications::Submitter.new(
            person_application:
              user.person_applications.create(
                bank_client: Vault::Client::TP_FBO_KEY
              ),
            submission_params: submission_params(user)
          )
        end
    end

    def submit_account_application; end
    def create_team; end

    def submission_params(user)
      {
        citizenship: user.profile.citizenship,
        date_of_birth: user.profile.date_of_birth,
        email_address: user.email,
        first_name: user.profile.legal_first_name || user.first_name,
        last_name: user.last_name,
        middle_name: nil,
        phone_number: user.phone_number,
        physical_address: {
          street_line_1: user.profile.street_address_1,
          street_line_2: user.profile.street_address_2,
          city: user.profile.city,
          state: user.profile.state,
          postal_code: user.profile.zipcode
        },
        tin: user.profile.ssn_token,
        userdata: { user_id: user.id }
      }
    end
  end
end
