module PersonApplications
  module Creators
    class Owner
      attr_reader :user,
                  :errors,
                  :bank_client,
                  :kyc_model,
                  :force_new_application

      def initialize(
        user:,
        kyc_model: Alloy::Utils::ZETA_JOURNEY_V1,
        bank_client: nil,
        force_new_application: false
      )
        @user = user
        @bank_client = bank_client || Bank.default_bank.bank_client
        @kyc_model = kyc_model
        @force_new_application = force_new_application
        @errors = []
      end

      def process
        store_legal_first_name
        person_application
      end

      def store_legal_first_name
        return if user.legal_first_name.present?

        user.update(legal_first_name: user.first_name)
      end

      def person_application
        return @person_application if @person_application

        if force_new_application || existing_approval.nil?
          # invalidate previous applications from KYC reusage
          user.person_applications.valid.map(&:invalidate)

          @person_application =
            user.person_applications.create(
              bank_client:,
              kyc_model:,
              identity_id: user.identity_id,
              kyc_required: existing_approval.present? ? false : true,
              kyc_status: existing_approval&.kyc_status,
              kyc_entity_token: existing_approval&.kyc_entity_token,
              kyc_journey_token: existing_approval&.kyc_journey_token,
              kyc_journey_status: existing_approval&.kyc_journey_status,
              kyced_at: existing_approval&.kyced_at,
              kyced_parent: existing_approval
            )
        else
          @person_application = existing_approval
        end
      end

      def existing_approval
        @existing_approval ||=
          PersonApplication.where(user:)
                           .valid
                           .usable
                           .where(
                             kyc_status: PersonApplication::APPROVED_STATUS, kyc_mode: Alloy::Utils::USABLE_OWNER_MODElS
                           )
                           .order(:updated_at)
                           .last
      end
    end
  end
end
