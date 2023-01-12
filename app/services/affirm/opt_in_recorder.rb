module Affirm
  class OptInRecorder
    attr_reader :user, :errors, :status
    delegate :opt_in_record, to: :status

    def initialize(user:, status: nil)
      @user = user
      @status = status || Affirm::Status.new(user: user)
      @errors = []
    end

    def process
      if status.disqualified? || status.opted_out?
        msg =
          if status.disqualified?
            'User has already shared data with Affirm'
          else
            'User has already opted out of sharing data with Affirm'
          end
        errors << msg
        record_error("#{msg} (#{status.state})")
        return false
      end

      return true if status.opted_in?

      create_user_in_affirm
      return false if errors.present?

      if opt_in_record.account_creation_url.present?
        true
      else
        record_error(
          'User created in Affirm, but account creation URL is missing',
          {
            response_status: create_response.status,
            response: create_response.data.to_h
          }
        )
        false
      end
    end

    private

    def create_user_in_affirm
      if create_response.success?
        opt_in_record.update(
          opted_in_at: Time.current,
          integration_metadata:
            opt_in_record.integration_metadata.merge(create_response.data.to_h)
        )
      else
        msg = 'Recieved an error while trying to share data with Affirm'
        errors << msg

        record_error(
          msg,
          {
            response_status: create_response.status,
            response: create_response.data.to_h
          }
        )

        false
      end
    end

    def create_response
      @create_response ||= affirm_api.create(user: user)
    end

    def affirm_api
      Vault::Client.new(context: nil).affirm_user_api
    end

    def record_error(msg, data = {})
      ErrorLog.create(
        message: msg,
        location: "#{self.class}#process",
        source: user,
        data:
          { user_id: user.id, data_sharing_opt_in_id: opt_in_record&.id }.merge(
            data
          )
      )
    end
  end
end
