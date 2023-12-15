module AccountApplications
  module Creators
    class Standard
      attr_reader :account_application,
                  :errors,
                  :response,
                  :person_applications,
                  :skip_notifications,
                  :team_id,
                  :account_type,
                  :kyc_model,
                  :async_submit

      def initialize(
        person_applications:,
        team_id: nil,
        skip_notifications: false,
        override_ikey: false,
        account_type: nil,
        kyc_model: nil,
        async_submit: true
      )
        @person_applications = person_applications
        @skip_notifications = skip_notifications
        @override_ikey = override_ikey
        @team_id = team_id
        @account_type =
          if person_applications.one?
            Account::INDIVIDUAL_TYPE
          else
            Account::JOINT_TYPE
          end
        @kyc_model =
          if account_type == Account::JOINT_TYPE
            kyc_model || ENV.fetch('JOINT_KYC_MODEL', Alloy::Utils::ZETA_MODEL)
          else
            kyc_model || ENV.fetch('IND_KYC_MODEL', Alloy::Utils::ZETA_MODEL)
          end
        @async_submit = async_submit
        @errors = []
      end

      def process
        validate
        return false if errors.present?

        saved =
          begin
            account_application.save
          rescue ActiveRecord::RecordNotUnique
            false
          end

        unless saved
          errors << {
            account_application:
              "could not be saved: #{
                account_application.errors.full_messages.join(', ')
              }"
          }

          ErrorLog.create(
            source: account_application,
            data: {
              person_application_ids: person_applications.map(&:id).compact
            },
            location: "#{self.class.name}#process",
            message: 'application_creation_failed'
          )
          return false
        end
        person_applications.map do |pa|
          account_application.account_person_applications.create(
            person_application: pa
          )
        end

        AccountApplications::Processor
          .new(account_application: account_application.reload)
          .process(async: async_submit)
        account_application.reload
      end

      def account_application
        return @account_application if @account_application
        @account_application =
          AccountApplication.new(
            status: 'pending',
            product: AccountApplication::PRODUCT,
            bank_client: person_applications.first.bank_client,
            skip_notifications: skip_notifications,
            account_type: account_type,
            kyc_model: kyc_model,
            idempotency_key:
              if @override_ikey
                SecureRandom.hex
              else
                Base64.encode64(
                  "#{person_applications.map(&:user_id).join(',')}-#{AccountApplication::PRODUCT}-#{person_applications.first.bank_client}-1"
                )
              end,
            team_id: team_id
          )

        @account_application
      end

      private

      def validate
        users = person_applications.map(&:user)

        errors << { user: 'must be present' } unless users.all?(&:present?)

        unless users.all?(&:can_apply_for_account?)
          errors << { user: 'is ineligible for new account' }
        end

        unless account_application.person_applications.all? do |pa|
                 pa.external_id.present?
               end
          errors << { user: 'missing valid person application id' }
        end

        if account_application&.persisted? && account_application.tp_id
          errors << { account_application: 'was already submitted' }
        end
      end
    end
  end
end
