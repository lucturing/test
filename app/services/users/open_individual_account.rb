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

      fake_identity =
        PfmUser.create(
          first_name: 'Fake',
          last_name: 'Partner',
          phone_number: nil,
          email: "fake-partner-#{user.id}-#{Time.current.to_i}@askzeta.com",
          password: SecureRandom.hex
        )

      unless fake_identity.persisted?
        Rails.logger.debug fake_identity.errors.full_messages
        raise Exception.new('fake identity could not be saved')
      end

      fake_partner = User.create(pfm_user: fake_identity)

      unless fake_partner.persisted?
        raise Exception.new('fake partner could not be generated')
      end

      Relationship.create_couple(
        user: user,
        partner: fake_partner,
        status: 'other'
      )

      submitter =
        AccountApplications::IndividualSubmitter.new(
          person_application: person_application,
          fake_partner: fake_partner,
          automatically_issue_cards: true
        )
      submitter.process
      account_app = submitter.account_application
    end
  end
end
