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
      store_legal_first_name
      return false unless person_application.persisted?
      if submit_to_baas && person_application.external_id.nil?
        submitter.process
        if submitter.success?
          return person_application.reload
        else
          @errors = submitter.errors
          return false
        end
      end
      person_application
    end

    def submitter
      @submitter ||= Tp::Submitter.new(person_application: person_application)
    end

    def store_legal_first_name
      return unless user.is_a?(User) # companions dont have this.
      return if user.legal_first_name.present?
      user.update(legal_first_name: user.first_name)
    end

    def companion_app?
      kyc_model.in?(
        [
          Alloy::Utils::COMPANION_ADULT_MODEL,
          Alloy::Utils::COMPANION_MINOR_MODEL
        ]
      )
    end

    def person_application
      return @person_application if @person_application

      existing =
        if companion_app?
          nil
        else
          user.person_applications.valid.usable.order(:submitted_at).last
        end

      if force_new_application || existing.nil?
        user.person_applications.valid.map(&:invalidate)
        @person_application =
          user.person_applications.create(
            bank_client: bank_client,
            kyc_model: kyc_model,
            kyc_required: previously_approved.present? ? false : true,
            kyc_status: previously_approved&.kyc_status,
            kyced_parent: previously_approved
          )
      else
        @person_application = existing
      end
    end

    def previously_approved
      return nil if companion_app?

      @previously_approved ||=
        user
          .person_applications
          .valid
          .where(kyc_status: PersonApplication::APPROVED_STATUS)
          .order(:updated_at)
          .last
    end
  end
end
