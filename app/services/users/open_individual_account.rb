module Users
  class OpenIndividualAccount
    class Error < StandardError
    end
    attr_reader :user

    def initialize(user:)
      @user = user
    end

    def process
      unless person_application.present?
        raise Error, 'user doesnt have a valid existing person application'
      end

      unless person_application.external_id.present?
        raise Error, 'existing person application doesnt have an external id'
      end

      account_app_submitter.process
      account_app_submitter.account_application
    end

    def account_application
      account_app_submitter.account_application
    end

    def person_application
      return @person_application if @person_application

      if needs_new_person_app?
        @person_application =
          user.person_applications.create(
            bank_client: Bank.default_bank.bank_client
          )
        submitter =
          PersonApplications::Submitter.new(
            person_application: @person_application
          )
        submitter.process
        @person_application.reload
      else
        @person_application =
          approved_person_apps.order(submitted_at: :desc).first
      end
      @person_application
    end

    private

    def account_app_submitter
      @account_app_submitter ||=
        AccountApplications::IndividualSubmitter.new(
          person_application: person_application,
          skip_kyc: approved_person_apps.exists?
        )
    end

    def approved_person_apps
      @approved_person_apps ||= user.person_applications.approved
    end

    def needs_new_person_app?
      return true unless approved_person_apps.exists?

      last_person_app_submitted_at = approved_person_apps.maximum(:submitted_at)
      if last_person_app_submitted_at.blank? ||
           user.profile.address_updated_at.blank?
        return true
      end

      user.profile.address_updated_at > last_person_app_submitted_at
    end
  end
end
