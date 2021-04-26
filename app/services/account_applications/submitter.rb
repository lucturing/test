module AccountApplications
  class Submitter
    attr_reader :user,
                :partner,
                :account_application,
                :errors,
                :response,
                :retry_count,
                :account

    def initialize(user:, partner:)
      @user = user
      @partner = partner
      @retry_count = 0
      @errors = []
      build_app
    end

    def validate
      if user
        unless user.tp_id
          @errors << { user: 'does not have a valid person application id' }
        end
      else
        @errors << { user: 'must be present' }
      end

      if user
        unless user.tp_id
          @errors << { partner: 'does not have a valid person application id' }
        end
      else
        @errors << { partner: 'must be present' }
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

      while account_application.tp_id.nil? && retry_count <= 5
        @response =
          Treasury::Apply.new.create(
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

      if response.data.account_id.present?
        AccountApplications::Updater.new(
          account_application: account_application
        ).process
      else
        AccountApplications::UpdaterJob.perform_later(
          id: account_application.id
        )
      end
      account_application
    end

    def submission_params
      {
        primary_person_application_id: user.tp_id,
        product: account_application.product,
        person_applications: [
          { id: user.tp_id, roles: %w[owner signer] },
          { id: partner.tp_id, roles: %w[owner signer] }
        ]
      }
    end

    def build_app
      @account_application =
        AccountApplication.new(
          user_ids: [user.id, partner.id].compact,
          status: 'pending',
          product: AccountApplication::PRODUCT
        )
    end
  end
end
