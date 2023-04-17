module PlaidApi
  class WebhookHandler
    attr_reader :record

    def initialize(record:)
      @record = record
    end

    def params
      @params ||= OpenStruct.new(record.params)
    end

    def process
      return false unless counterparty
      case params.webhook_type
      when 'AUTH'
        handle_auth_update
      when 'ITEM'
        handle_item_update
      when 'TRANSACTIONS'
        handle_transactions_update
      end
      record.update(processed_at: Time.current)
    end

    def counterparty
      @counterparty ||= Counterparty.find_by(plaid_webhook_id: params.item_id)
    end

    def handle_auth_update
      code = params.webhook_code
      if code == 'AUTOMATICALLY_VERIFIED'
        Counterparties::AchUpdaterJob.perform_later(
          counterparty_id: counterparty.id
        )
      elsif code == 'VERIFICATION_EXPIRED'
        counterparty.update(plaid_verification_expired_at: Time.current)
      end
    end

    def handle_transactions_update
      if params.webhook_code == 'ERROR' || params&.error
        handle_error_code
      elsif params.webhook_code == 'HISTORICAL_UPDATE'
        counterparty.update(plaid_historical_update_completed_at: Time.current)
        counterparty.sync_plaid_recurring_data
      end
    end

    def handle_item_update
      if params.webhook_code == 'ERROR' || params&.error
        handle_error_code
      elsif params.webhook_code == 'USER_PERMISSION_REVOKED'
        counterparty.update(linked: false)
      end
    end

    private

    def handle_error_code
      e = params.error['error_code']
      if e.in?(
           %w[
             ITEM_LOGIN_REQUIRED
             INSTITUTION_NOT_RESPONDING
             NO_ACCOUNTS
             MFA_NOT_SUPPORTED
           ]
         )
        counterparty.update(linked: false)
      elsif e.in?(
            %w[
              ITEM_NOT_SUPPORTED
              INSUFFICIENT_CREDENTIALS
              USER_PERMISSION_REVOKED
            ]
          )
        counterparty.update(linked: false, deleted_at: Time.current)
      else
        Raven.capture_message("Unimplemented Item Webhook Error Code: #{e}")
      end
    end
  end
end
