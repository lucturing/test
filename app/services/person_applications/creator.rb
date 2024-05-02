module PersonApplications
  class Creator
    attr_reader :user,
                :person_application,
                :submission_params,
                :errors,
                :bank_client,
                :kyc_model,
                :submit_to_baas,
                :force_new_application
    :response

    def initialize(
      user:,
      kyc_model: Alloy::Utils::ZETA_MODEL,
      bank_client: nil,
      submit_to_baas: true,
      force_new_application: false
    )
      @user = user
      @bank_client = bank_client || Bank.default_bank.bank_client
      @kyc_model = kyc_model
      @submit_to_baas = submit_to_baas
      @force_new_application = force_new_application
      @errors = []
    end

    def process
      return nil unless person_application.persisted?
      return person_application if person_application.external_id.present?
      return person_application unless submit_to_baas

      submitter.process
      if submitter.success?
        person_application.reload
      else
        @errors = submitter.errors
        return nil
      end
    end

    def submitter
      @submitter ||= Tp::Submitter.new(person_application: person_application)
    end

    def creator
      @creator ||=
        if kyc_model == Alloy::Utils::COMPANION_ADULT_MODEL
          Creators::Companion
        elsif kyc_model == Alloy::Utils::COMPANION_MINOR_MODEL
          Creators::Companion
        else
          Creators::Owner
        end.new(
          user: user,
          bank_client: bank_client,
          force_new_application: force_new_application
        )
    end

    def person_application
      @person_application ||= creator.process
    end
  end
end
