module AccountApplications
  class Submitter
    attr_reader :user_application,
                :partner_application,
                :account_application,
                :errors,
                :response,
                :retry_count,
                :account

    def initialize(user_application:, partner_application:)
      @user_application = user_application
      @partner_application = partner_application
      @retry_count = 0
      @errors = []
      build_app
    end

    def user
      @user ||= user_application.user
    end

    def partner
      @partner ||= partner_application.user
    end

    def validate
      if user
        all_have_ids =
          account_application.person_applications.select do |pa|
            pa.external_id.to_s.present?
          end.count == account_application.person_applications.count
        unless all_have_ids
          @errors << { user: 'does not have a valid person application id' }
        end
      else
        @errors << { user: 'must be present' }
      end
    end

    def process
      validate

      # In case of re-processing
      if account_application&.persisted? && account_application.tp_id
        @errors << { account_application: 'was already submitted' }
      end

      return nil if errors.present?

      account_application.save

      unless account_application.persisted?
        ErrorLog.create(
          source: account_application,
          data: { user_id: user.id, partner_id: partner.id },
          location: 'AccountApplications::Submitter#process',
          message: 'application_creation_failed'
        )
        return nil
      end

      Canary::Feeder.trigger(
        'account_applications.submission_checker',
        {
          id: account_application.id,
          async: true,
          wait_until: 5.minutes.from_now
        }
      )

      while account_application.tp_id.nil? && retry_count <= 5
        @response =
          account_application.vault_client.apply_api.create(
            idempotency_key: account_application.idempotency_key,
            params: submission_params
          )
        if response.success? && response.data.id
          handle_success
        else
          ErrorLog.create(
            source: account_application,
            data: response.to_h,
            location: 'AccountApplications::Submitter#process',
            message: 'application_submission_failed'
          )
          @retry_count += 1
        end
      end
    end

    def handle_success
      account_application.update(
        response: response.status,
        status: response.data.status,
        tp_id: response.data.id
      )
      account_application.users.map(&:profile).map(&:scrub_sensitive_data)

      AccountApplications::UpdaterJob.perform_later(id: account_application.id)
      account_application
    end

    def submission_params
      {
        primary_person_application_id: user_application.external_id,
        product: account_application.product,
        person_applications:
          account_application.person_applications.map do |app|
            { id: app.external_id, roles: %w[owner signer] }
          end
      }
    end

    def build_app
      @account_application =
        AccountApplication.new(
          user_ids: [user.id, partner.id].compact,
          status: 'pending',
          product: AccountApplication::PRODUCT,
          bank_client: user_application.bank_client,
          person_application_ids: [user_application.id, partner_application.id]
        )
    end
  end
end
