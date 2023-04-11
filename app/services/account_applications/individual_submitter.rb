module AccountApplications
  class IndividualSubmitter
    attr_reader :account_application,
                :errors,
                :response,
                :person_application,
                :skip_notifications,
                :automatically_issue_cards,
                :skip_kyc

    delegate :user, to: :person_application
    delegate :status, :tp_id, to: :account_application

    KYC_EXEMPT_ACCOUNT_PRODUCT_ID = ENV.fetch('KYC_EXEMPT_ACCOUNT_PRODUCT_ID')
    KYC_INDIVIDUAL_ACCOUNT_PRODUCT_ID =
      ENV.fetch('KYC_INDIVIDUAL_ACCOUNT_PRODUCT_ID')

    def initialize(
      person_application:,
      skip_notifications: false,
      override_ikey: false,
      automatically_issue_cards: false,
      skip_kyc: true
    )
      @person_application = person_application
      @skip_notifications = skip_notifications
      @override_ikey = override_ikey
      @automatically_issue_cards = automatically_issue_cards
      @skip_kyc = skip_kyc
      @errors = []
      validate
    end

    def process
      return false unless errors.blank?

      unless account_application.save
        errors << {
          account_application:
            "could not be saved: #{
              account_application.errors.full_messages.join(', ')
            }"
        }

        ErrorLog.create(
          source: account_application,
          data: {
            user_id: user.id
          },
          location: "#{self.class.name}#process",
          message: 'application_creation_failed'
        )
        return false
      end

      Canary::Feeder.trigger(
        'account_applications.submission_checker',
        {
          id: account_application.id,
          async: true,
          wait_until: 5.minutes.from_now
        }
      )

      submit_account_application
      tp_id.present?
    end

    def account_application
      @account_application ||=
        AccountApplication.new(
          user_ids: [user.id].compact,
          status: 'pending',
          product: AccountApplication::PRODUCT,
          bank_client: person_application.bank_client,
          person_application_ids: [person_application.id],
          skip_notifications: skip_notifications,
          automatically_issue_cards: automatically_issue_cards,
          idempotency_key: @override_ikey ? nil : SecureRandom.hex,
          account_type: Account::INDIVIDUAL_TYPE
        )
    end

    private

    def submit_account_application
      retry_count = 0
      while account_application.tp_id.nil? && retry_count <= 5
        @response =
          account_application.vault_client.apply_api.create(
            idempotency_key: account_application.idempotency_key,
            params: submission_params
          )
        if response.success? && response.data.id
          account_application.update(
            response: response.status,
            status: response.data.status,
            tp_id: response.data.id
          )
          AccountApplications::UpdaterJob.perform_later(
            id: account_application.id
          )
          account_application
        else
          ErrorLog.create(
            source: account_application,
            data: response.to_h,
            location: "#{self.class.name}#process",
            message: 'application_submission_failed'
          )
          retry_count += 1
        end
      end
      if !response.success?
        errors << {
          account_application:
            "AccountApplication #{
              account_application.id
            } could not be created via API: Received status #{
              response.status
            }, body #{response.data.to_h}"
        }
      end
    end

    def validate
      return if @validated

      unless user.can_apply_for_account?
        errors << { user: 'is ineligible for new account' }
      end

      errors << { user: 'must be present' } unless user.present?

      unless account_application.person_applications.all? do |pa|
               pa.external_id.present?
             end
        errors << { user: 'missing valid person application id' }
      end

      if account_application&.persisted? && account_application.tp_id
        errors << { account_application: 'was already submitted' }
      end

      @validated = true
    end

    def submission_params
      {
        primary_person_application_id: person_application.external_id,
        product: account_application.product,
        person_applications: [
          { id: person_application.external_id, roles: %w[owner signer] }
        ],
        account_product_id:
          if skip_kyc
            KYC_EXEMPT_ACCOUNT_PRODUCT_ID
          else
            KYC_INDIVIDUAL_ACCOUNT_PRODUCT_ID
          end
      }
    end
  end
end
