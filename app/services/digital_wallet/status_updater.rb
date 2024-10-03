module DigitalWallet
  class StatusUpdater
    attr_reader :dwt, :new_status, :errors

    delegate :vault_client, :card, :external_id, to: :dwt
    def initialize(digital_wallet_token:, new_status:)
      @dwt = digital_wallet_token
      @new_status = new_status
      @errors = []
    end

    def process
      if dwt.status == ::DigitalWalletToken::TERMINATED
        errors << { status: 'Token has already been terminated.' }
        return false
      end

      unless new_status.in?(::DigitalWalletToken::VALID_STATUSES)
        errors << { status: %("#{new_status}" is not a valid status.) }
        return false
      end

      if response.success?
        token_upserter.process
        dwt.reload
      else
        ErrorLog.create(
          location: "#{self.class.name}#process",
          data: {
            digital_wallet_token_id: dwt.id,
            response: response.data
          },
          message: 'Error updating digital wallet token status',
          source: dwt
        )
        errors << { status: error_message }
        false
      end
    end

    private

    def token_upserter
      @token_upserter ||= ::DigitalWallet::TokenUpserter.new(
        tp_data: response.data,
        card:
      )
    end

    def response
      @response ||= dwt.vault_client.update_token(
        id: external_id,
        status: new_status
      )
    end

    def error_message
      case new_status
      when ::DigitalWalletToken::ACTIVE
        'Error activating card in digital wallet'
      when ::DigitalWalletToken::SUSPENDED
        'Error suspending card from digital wallet'
      when ::DigitalWalletToken::DELETED
        'Error deleting card from digital wallet'
      else
        'Error updating token status'
      end
    end
  end
end
