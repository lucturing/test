module AccountApplications
  class Submitter
    attr_reader :account_application, :errors, :response

    def initialize(
      user_application:,
      partner_application:,
      team_id: nil,
      skip_notifications: false,
      automatically_issue_cards: false,
      override_ikey: false
    )
      @user_application = user_application
      @partner_application = partner_application
      @team_id = team_id
      @skip_notifications = skip_notifications
      @automatically_issue_cards = automatically_issue_cards
      @override_ikey = override_ikey
      @errors = []
    end

    def valid?
      validate
      errors.blank?
    end

    def status
      account_application&.status
    end

    def success?
      account_application.tp_id.present?
    end

    def process
      return false unless valid?

      unless account_application.save
        log_creation_failure
        return false
      end

      schedule_canary_monitoring
      submit_account_application
      success?
    end

    def ikey_override
      return nil unless @override_ikey
      SecureRandom.hex
    end

    def account_application
      @account_application ||=
        AccountApplication.new(
          user_ids: [user.id, partner.id].compact,
          status: 'pending',
          product: AccountApplication::PRODUCT,
          bank_client: user_application.bank_client,
          person_application_ids: [user_application.id, partner_application.id],
          skip_notifications: skip_notifications,
          team_id: team_id,
          automatically_issue_cards: automatically_issue_cards,
          idempotency_key: ikey_override
        )
    end

    private

    attr_reader :user_application,
                :partner_application,
                :skip_notifications,
                :team_id,
                :automatically_issue_cards

    def submit_account_application
      retry_count = 0
      while account_application.tp_id.nil? && retry_count <= 5
        @response =
          account_application.vault_client.apply_api.create(
            idempotency_key: account_application.idempotency_key,
            params: submission_params
          )
        if response.success? && response.data.id
          handle_success
        else
          log_api_failure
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

    def schedule_canary_monitoring
      Canary::Feeder.trigger(
        'account_applications.submission_checker',
        {
          id: account_application.id,
          async: true,
          wait_until: 5.minutes.from_now
        }
      )
    end

    def log_api_failure
      ErrorLog.create(
        source: account_application,
        data: response.to_h,
        location: "#{self.class.name}#process",
        message: 'application_submission_failed'
      )
    end

    def log_creation_failure
      errors << {
        account_application:
          "could not be saved: #{
            account_application.errors.full_messages.join(', ')
          }"
      }

      ErrorLog.create(
        source: account_application,
        data: {
          user_id: user.id,
          partner_id: partner.id
        },
        location: "#{self.class.name}#process",
        message: 'application_creation_failed'
      )
    end

    def user
      @user ||= user_application.user
    end

    def partner
      @partner ||= partner_application.user
    end

    def validate
      return if @validated

      unless [user, partner].all?(&:present?)
        errors << { user: 'must be present' }
      end

      unless [user, partner].all?(&:can_apply_for_account?)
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

      @validated = true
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
  end
end
