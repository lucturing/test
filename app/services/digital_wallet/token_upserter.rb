module DigitalWallet
  class TokenUpserter
    attr_reader :tp_data, :card, :skip_notifications

    def initialize(tp_data:, card:, skip_notifications: false)
      @tp_data = tp_data
      @skip_notifications = skip_notifications
      @card = card
    end

    def process
      token_record.update(params)

      send_notification if !skip_notifications
    rescue ActiveRecord::RecordNotUnique
      token_record = DigitalWalletToken.find_by(external_id: tp_data['id'])
      token_record.update(params)
    end

    def token_record
      @token_record ||=
        DigitalWalletToken
          .find_or_initialize_by(external_id: tp_data['id'])
          .tap { |token| @new_token = token.new_record? }
    end

    def params
      {
        api_response: tp_data,
        card: card,
        device_id: tp_data.dig('device', 'device_id'),
        device_location: tp_data.dig('device', 'location'),
        device_name: tp_data.dig('device', 'name'),
        device_type: tp_data.dig('device', 'type'),
        external_created_at: tp_data['created_at'],
        external_updated_at: tp_data['updated_at'],
        fulfillment: tp_data['fulfillment'],
        network: tp_data.dig('token_service_provider', 'network'),
        pan_reference_id:
          tp_data.dig('token_service_provider', 'pan_reference_id'),
        status: tp_data['status'],
        token_pan_last4:
          tp_data.dig('token_service_provider', 'token_pan_last4'),
        token_reference_id:
          tp_data.dig('token_service_provider', 'token_reference_id'),
        token_requestor_id:
          tp_data.dig('token_service_provider', 'token_requestor_id'),
        token_requestor_name:
          tp_data.dig('token_service_provider', 'token_requestor_name')
      }
    end

    def new_token?
      @new_token ||= token_record.new_record?
    end

    def new_activation?
      (new_token? || !token_record.active?) &&
        tp_data['status'] == DigitalWalletToken::ACTIVE
    end

    def new_request_declined?
      (new_token? || !token_record.declined?) &&
        tp_data['status'] == DigitalWalletToken::REQUEST_DECLINED
    end

    def send_notification
      # Send notif if skip_notifications is false:
      # 1. New token that is in a notifiable status
      # 2. Existing token that was not active and is now active
      # 3. Existing token that was not declined and is now declined

      return unless token_record.should_notify?

      if new_activation?
        ActivityEvent.create(
          user: card.user,
          event: Activity::CardEvents::Tokenized::EVENT,
          meta: {
            id: token_record.id
          }
        )
      elsif new_request_declined?
        ActivityEvent.create(
          user: card.user,
          event: Activity::CardEvents::TokenizationFailed::EVENT,
          meta: {
            id: token_record.id
          }
        )
      end
    end
  end
end
