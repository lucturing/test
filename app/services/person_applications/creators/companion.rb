module PersonApplications
  module Creators
    class Companion
      attr_reader :user,
                  :errors,
                  :bank_client,
                  :kyc_model,
                  :force_new_application

      alias companion user

      def initialize(
        user:,
        kyc_model: Alloy::Utils::ZETA_MODEL,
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
        person_application
      end

      def person_application
        return @person_application if @person_application

        if force_new_application
          # invalidate previous applications from KYC reusage
          user.person_applications.valid.map(&:invalidate)
        end

        # existing approval matches for the same companion (not identity)
        # as this companion. It can be flat out reused.
        if existing_approval && existing_approval.user_id == user.id
          @person_application = existing_approval
        end

        attrs =
          if existing_approval.nil?
            { kyc_required: true }
          else
            {
              kyc_required: false,
              kyc_status: existing_approval.kyc_status,
              kyc_entity_token: existing_approval.kyc_entity_token,
              kyc_journey_token: existing_approval.kyc_journey_token,
              kyc_journey_status: existing_approval.kyc_journey_status,
              kyced_at: existing_approval.kyced_at,
              kyced_parent: existing_approval
            }
          end.merge(
            bank_client: bank_client,
            kyc_model: kyc_model,
            identity_id: user.identity_id
          )

        @person_application = user.person_applications.create(attrs)
      end

      def existing_approval
        @existing_approval ||=
          PersonApplication
            .where(identity_id: companion.identity_id, kyc_model: kyc_model)
            .valid
            .usable
            .where(kyc_status: PersonApplication::APPROVED_STATUS)
            .order(:updated_at)
            .last
      end
    end
  end
end
