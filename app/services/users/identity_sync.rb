module Users
  class IdentitySync
    attr_reader :user, :response

    def initialize(user:)
      @user = user
    end

    def data
      {
        email: user.email,
        phone_number: user.phone_number,
        preferred_first_name: user.first_name,
        legal_first_name: user.legal_first_name,
        last_name: user.last_name
      }
    end

    def response
      @response ||= Heimdall::User.update(id: user.identity_id, data: data)
    rescue Faraday::ConnectionFailed => e
      OpenStruct.new(data: OpenStruct.new(id: nil, error: 'Connection Failed'))
    end

    def success?
      success = response.data&.id.present?
      user.profile.sync_with_upstream if success
      success
    end

    def process
      if success?
        return true
      else
        ErrorLog.create(
          location: "#{self.class}#process",
          source: user,
          message: 'Heimdall sync failed',
          escalation: ErrorLog::SRE_ESCALATION,
          data: {
            response: response
          }
        )
      end
    end
  end
end
