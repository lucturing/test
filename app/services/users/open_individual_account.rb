module Users
  class OpenIndividualAccount
    attr_reader :user, :new_person_application

    def initialize(user:, new_person_application: false)
      @user = user
      @new_person_application = new_person_application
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

    def process
      unless person_application.present?
        raise Exception.new(
                'user doesnt have a valid existing person application'
              )
      end
      unless person_application.external_id.present?
        raise Exception.new(
                'existing person application doesnt have an external id'
              )
      end

      submitter =
        AccountApplications::IndividualSubmitter.new(
          person_application: person_application,
          automatically_issue_cards: true
        )
      submitter.process
      account_app = submitter.account_application
    end
  end
end
