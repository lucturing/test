module FboMigration
  class AccountCreator
    def initialize(miser_account:)
      @miser_account = miser_account
      @users = miser_account.users
    end

    def process
      submit_person_applications
      submit_account_application
      create_team
    end

    private

    attr_reader :miser_account, :users

    def person_applications
      @person_applications ||=
        users.map do |user|
          PersonApplications::Submitter.new(
            person_application:
              user.person_applications.create(
                bank_client: Vault::Client::TP_FBO_KEY
              ).tap(&:process)
          )
        end
    end

    def submit_account_application; end
    def create_team; end
  end
end
