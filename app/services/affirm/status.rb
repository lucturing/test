module Affirm
  class Status
    NEEDS_CREATION = 'NEEDS_CREATION'
    NEEDS_PREQUALIFICATION = 'NEEDS_PREQUALIFICATION'
    PREQUALIFIED = 'PREQUALIFIED'
    CARD_ACTIVE = 'CARD_ACTIVE'
    DISQUALIFIED = 'DISQUALIFIED'

    REFRESH_WINDOW_MINUTES = 30
    MINIMUM_APP_VERSION = ENV.fetch('AFFIRM_MINIMUM_APP_VERSION', nil)

    attr_reader :user, :data

    delegate :state,
             :call_to_action,
             :opted_in_at?,
             :opted_out_at?,
             :last_update_at?,
             :last_update_at,
             to: :opt_in_record,
             allow_nil: true

    alias_method :opted_in?, :opted_in_at?
    alias_method :opted_out?, :opted_out_at?

    def initialize(user:)
      @user = user
    end

    def needs_refresh?
      return false if !opted_in_at? || opted_out_at? || disqualified?
      return true unless last_update_at?

      last_update_at < REFRESH_WINDOW_MINUTES.minutes.ago
    end

    def needs_opt_in?
      return false if opted_in_at? || opted_out_at?

      state == NEEDS_CREATION
    end

    def disqualified?
      state == DISQUALIFIED
    end

    def refresh
      if refresh_data.success?
        @data = OpenStruct.new(refresh_data.data)
        opt_in_record.update(
          last_update_at: Time.current,
          integration_metadata:
            opt_in_record.integration_metadata.merge(data.to_h)
        )
      else
        ErrorLog.create(
          source: user,
          location: "#{self.class}#refresh",
          message: 'Affirm data refresh failed',
          data: {
            user_id: user.id,
            data_sharing_opt_in_id: opt_in_record&.id,
            response_status: refresh_data.status,
            response: refresh_data.data.to_h
          }
        )
        false
      end
    end

    def opt_in_record
      @opt_in_record ||=
        user.data_sharing_opt_ins.create_or_find_by(
          partner: DataSharingOptIn.partners[:affirm]
        )
    end

    private

    def refresh_data
      @refresh_data ||= affirm_api.get_status(user: user)
    end

    def affirm_api
      @affirm_api ||= Vault::Client.new(context: nil).affirm_user_api
    end
  end
end
