module Affirm
  class Status
    NEEDS_CREATION = 'NEEDS_CREATION'
    NEEDS_PREQUALIFICATION = 'NEEDS_PREQUALIFICATION'
    PREQUALIFIED = 'PREQUALIFIED'
    CARD_ACTIVE = 'CARD_ACTIVE'
    DISQUALIFIED = 'DISQUALIFIED'

    attr_reader :user

    delegate :state, :call_to_action, to: :opt_in_record, allow_nil: true

    def initialize(user:)
      @user = user
    end

    def needs_refresh?
      return true unless opt_in_record.last_update_at?
      opt_in_record.last_update_at < 30.minutes.ago
    end

    def needs_opt_in?
      return false if opt_in_record&.opted_in_at?

      state == NEEDS_CREATION
    end

    def disqualified?
      state == DISQUALIFIED
    end

    def refresh
      if refresh_data.success?
        data = OpenStruct.new(refresh_data.data)
        opt_in_record.update(
          last_update_at: Time.current,
          integration_metadata: data.to_h
        )
      end
    end

    def refresh_data
      affirm_api.get_status(user: user)
    end

    def affirm_api
      @affirm_api ||= Vault::Client.new(context: nil).affirm_user_api
    end

    def opt_in_record
      @opt_in_record ||=
        user.data_sharing_opt_ins.create_or_find_by(
          partner: DataSharingOptIn.partners[:affirm]
        )
    end
  end
end
