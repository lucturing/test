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

      submitter =
        AccountApplications::IndividualSubmitter.new(
          person_application: person_application
        )
      submitter.process
      account_app = submitter.account_application
    end

    def person_application
      return @person_application if @person_application

      if new_person_application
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
          user
            .accounts
            .open
            .last
            .account_application
            .person_applications
            .find_by(user: user)
      end
      @person_application
    end

    private

    def new_person_application
      last_person_app_submitted_at =
        user
          .person_applications
          .where.not(external_id: nil)
          .maximum(:submitted_at)
      if last_person_app_submitted_at.blank? ||
           user.profile.address_updated_at.blank?
        return true
      end

      user.profile.address_updated_at > last_person_app_submitted_at
    end
  end
end
