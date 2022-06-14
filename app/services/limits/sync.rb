module Limits
  class Sync
    class SyncError < StandardError
    end
    attr_reader :limit_restriction
    delegate :limited_object, to: :limit_restriction, allow_nil: true

    def initialize(limit_restriction:)
      @limit_restriction = limit_restriction
    end

    def process
      # Only updates virtual cards for now
      if limited_object.is_a?(Card) && limited_object.virtual?
        handle_card_update
      end
    end

    private

    def handle_card_update
      return if limited_object.deactivated?

      controls =
        if limit_restriction.restricted_mccs.include?(
             Fraud::AccountMccRestrictionUpdater::GAS_STATION_CODE
           )
          {
            type: 'spend_limit',
            version: 1,
            restriction: 'allow',
            mccs: [Fraud::AccountMccRestrictionUpdater::GAS_STATION_CODE]
          }
        else
          {
            type: 'spend_limit',
            version: 1,
            amount: amount_in_dollars,
            interval: 'rolling',
            window: window_in_hours
          }
        end

      response =
        limited_object.vault_client.card_api.update(
          id: limited_object.tp_id,
          params: {
            card_controls: {
              name: 'daily_spending_limit',
              controls: [controls]
            }
          }
        )
      if response.success?
        limit_restriction.last_synced_at = Time.current
        limit_restriction.save(touch: false) # dont change updated_at timestamp.
      else
        ErrorLog.create(
          data: response.to_h,
          location: 'Limits::Sync#handle_card_update',
          message: 'Syncing a limit failed',
          source: limit_restriction
        )
        raise(
          SyncError,
          "Unable to sync limit restriction #{limit_restriction.id} to TP"
        )
      end
    end

    def amount_in_dollars
      '%.2f' % (limit_restriction.amount_in_cents / 100.0)
    end

    def window_in_hours
      case limit_restriction.period
      when LimitRestriction::PERIOD_DAY
        12
        # Only daily limits are currently supported for cards
        # when LimitRestriction::PERIOD_WEEK
        #   168
        # when LimitRestriction::PERIOD_MONTH
        #   744
      end
    end
  end
end
